-- =====================================================================
-- University Campus Alliance - ETL IN SQL (Part 2: Warehouse)
-- Owner: Guilherme
-- Loads the star schema from the integration layer.
-- Run after: 20_warehouse_schema.sql
--
--   EXTRACT   : 7 member backups -> stg_ schemas (01_staging)
--   TRANSFORM : stg_ -> integration views (names, terms, status, DQ flags)
--   LOAD      : integration -> dw dimensions + fact   <- THIS SCRIPT
--
-- Strategy: FULL REFRESH. Every run empties the warehouse and reloads it
-- inside ONE transaction, so the Board never sees a half-loaded warehouse.
-- Run it again any time a member sends new data:  CALL dw.run_etl();
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Secret key for pseudonymisation (created ONCE, never in the warehouse)
--    Same key on every run -> the same student always gets the same pseudonym.
--    Part 3 (Protect) restricts this schema to the ETL role only.
-- ---------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS secure;

CREATE TABLE IF NOT EXISTS secure.pseudonym_key (
    key_id      INTEGER PRIMARY KEY DEFAULT 1 CHECK (key_id = 1),   -- only one row
    secret_salt TEXT      NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO secure.pseudonym_key (secret_salt)
SELECT gen_random_uuid()::TEXT
WHERE NOT EXISTS (SELECT 1 FROM secure.pseudonym_key);


-- ---------------------------------------------------------------------
-- 2. Pseudonymisation function
--    SHA-256( university_code | source_student_id | secret_salt )
--    Without the salt, nobody can rebuild the link to the real student,
--    even knowing that student ids are small numbers (1, 2, 3...).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION secure.pseudonymise(p_university_code CHAR(3),
                                               p_source_student_id INTEGER)
RETURNS CHAR(64)
LANGUAGE sql
STABLE
AS $$
    SELECT encode(
             sha256(convert_to(p_university_code || '|' || p_source_student_id || '|' || k.secret_salt,
                               'UTF8')),
             'hex')
    FROM secure.pseudonym_key k;
$$;


-- ---------------------------------------------------------------------
-- 3. Grade band (Irish honours classification) - one rule for all members
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION dw.grade_band(p_grade NUMERIC)
RETURNS VARCHAR(10)
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
             WHEN p_grade IS NULL THEN NULL
             WHEN p_grade >= 70   THEN 'First'
             WHEN p_grade >= 60   THEN '2:1'
             WHEN p_grade >= 50   THEN '2:2'
             WHEN p_grade >= 40   THEN 'Pass'
             ELSE 'Fail'
           END;
$$;


-- ---------------------------------------------------------------------
-- 4. The ETL procedure
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE dw.run_etl()
LANGUAGE plpgsql
AS $$
DECLARE
    v_run_id   INTEGER;
    v_facts    INTEGER;
    v_rejects  INTEGER;
BEGIN
    INSERT INTO dw.etl_run_log (started_at) VALUES (clock_timestamp())
    RETURNING run_id INTO v_run_id;

    -- 4.1 Empty the warehouse (fact first: it references the dimensions)
    TRUNCATE dw.fact_enrolment, dw.dim_student, dw.dim_module, dw.dim_term, dw.dim_university
        RESTART IDENTITY;

    -- 4.2 dim_university: one row per member
    INSERT INTO dw.dim_university (university_code, university_name, grade_scale)
    SELECT university_code, university_name, grade_scale
    FROM integration.university
    ORDER BY university_code;

    -- 4.3 dim_term: every standard term used by at least one valid enrolment
    INSERT INTO dw.dim_term (term_code, academic_year, semester, semester_name, term_sort)
    SELECT DISTINCT
           e.term_code,
           e.academic_year,
           e.semester,
           CASE e.semester WHEN 'S1' THEN 'Autumn' WHEN 'S2' THEN 'Spring' ELSE 'Summer' END,
           LEFT(e.academic_year, 4)::INTEGER * 10
             + CASE e.semester WHEN 'S1' THEN 1 WHEN 'S2' THEN 2 ELSE 3 END
    FROM integration.v_enrolment e
    WHERE e.dq_issue IS NULL
    ORDER BY 5;

    -- 4.4 dim_module: one row per module per university (module > course > department)
    INSERT INTO dw.dim_module (university_code, source_module_id, module_code, module_title,
                               module_credits, course_code, course_title, department_name)
    SELECT DISTINCT
           university_code, source_module_id, module_code, module_title,
           module_credits, course_code, course_title, department_name
    FROM integration.v_enrolment
    WHERE dq_issue IS NULL
    ORDER BY university_code, source_module_id;

    -- 4.5 dim_student: pseudonymised, test records excluded, no personal data
    INSERT INTO dw.dim_student (student_pseudonym, university_code, enrolment_year)
    SELECT secure.pseudonymise(s.university_code, s.source_student_id),
           s.university_code,
           EXTRACT(YEAR FROM s.enrolment_date)::INTEGER
    FROM integration.v_student s
    WHERE NOT EXISTS (SELECT 1
                      FROM integration.excluded_students x
                      WHERE x.university_code   = s.university_code
                        AND x.source_student_id = s.source_student_id)
    ORDER BY s.university_code, s.source_student_id;

    -- 4.6 fact_enrolment: valid rows only, surrogate keys looked up in each dimension
    INSERT INTO dw.fact_enrolment (university_key, student_key, module_key, term_key,
                                   source_enrolment_id, registration_date, enrolment_status,
                                   grade_value, is_graded, is_pass, grade_band)
    SELECT u.university_key,
           st.student_key,
           m.module_key,
           t.term_key,
           e.source_enrolment_id,
           e.registration_date,
           e.enrolment_status,
           e.grade_value,
           CASE WHEN e.grade_value IS NULL THEN 0 ELSE 1 END,
           CASE WHEN e.grade_value IS NULL THEN NULL
                WHEN e.grade_value >= 40   THEN 1 ELSE 0 END,
           dw.grade_band(e.grade_value)
    FROM integration.v_enrolment e
    JOIN dw.dim_university u ON u.university_code   = e.university_code
    JOIN dw.dim_term t       ON t.term_code         = e.term_code
    JOIN dw.dim_module m     ON m.university_code   = e.university_code
                            AND m.source_module_id  = e.source_module_id
    JOIN dw.dim_student st   ON st.student_pseudonym = secure.pseudonymise(e.university_code,
                                                                           e.source_student_id)
    WHERE e.dq_issue IS NULL;
    GET DIAGNOSTICS v_facts = ROW_COUNT;

    -- 4.7 Rejected rows: kept with the reason, never silently dropped
    INSERT INTO dw.etl_rejects (run_id, university_code, source_enrolment_id, grade_value, reason)
    SELECT v_run_id, university_code, source_enrolment_id, grade_value, dq_issue
    FROM integration.v_enrolment
    WHERE dq_issue IS NOT NULL;
    GET DIAGNOSTICS v_rejects = ROW_COUNT;

    -- 4.8 Close the run log
    UPDATE dw.etl_run_log
    SET finished_at   = clock_timestamp(),
        universities  = (SELECT COUNT(*) FROM dw.dim_university),
        terms         = (SELECT COUNT(*) FROM dw.dim_term),
        modules       = (SELECT COUNT(*) FROM dw.dim_module),
        students      = (SELECT COUNT(*) FROM dw.dim_student),
        facts_loaded  = v_facts,
        rows_rejected = v_rejects
    WHERE run_id = v_run_id;

    RAISE NOTICE 'ETL run %: % facts loaded, % rows rejected', v_run_id, v_facts, v_rejects;
END;
$$;


-- ---------------------------------------------------------------------
-- 5. Run it
-- ---------------------------------------------------------------------
CALL dw.run_etl();

SELECT * FROM dw.etl_run_log ORDER BY run_id DESC LIMIT 1;
