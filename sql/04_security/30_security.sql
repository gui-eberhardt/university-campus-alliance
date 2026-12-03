-- =====================================================================
-- University Campus Alliance - PROTECT THE DATA (Part 3)
-- Owner: Mile
-- Database : alliance_db
-- Run after: 03_warehouse/21_etl.sql (run it again if you rebuild dw)
--
-- Layers of protection
--   1. Pseudonymisation  : dim_student holds a SHA-256 hash, never names (done in 21_etl.sql)
--   2. Role-based access : 5 roles, least privilege (who can see which schema)
--   3. Data masking      : member staff see their students' contact data masked
--   4. Row-level security: member staff see ONLY their own university's rows
--   5. Aggregation       : the Board sees KPIs only, with small groups (< 5) suppressed
--   6. Re-identification : only the DPO, through one audited function
--
-- Who                     Sees
-- alliance_board          reporting.*  (aggregated KPIs, no student rows)
-- alliance_analyst        dw.* + reporting.* (pseudonymised rows, all members)
-- alliance_member_staff   dw.* + member_access.* - OWN university only
-- alliance_dpo            integration.* (personal data) + re-identification function
-- alliance_etl            everything (loads the warehouse)
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. ROLES (group roles: NOLOGIN, people log in as members of a role)
--    Roles belong to the whole PostgreSQL server, so we only create
--    them if they do not exist yet (the script can be re-run).
-- ---------------------------------------------------------------------
DO $$
DECLARE r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['alliance_etl', 'alliance_dpo', 'alliance_analyst',
                             'alliance_board', 'alliance_member_staff']
    LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
END $$;

COMMENT ON ROLE alliance_board        IS 'Alliance Board: aggregated KPIs only';
COMMENT ON ROLE alliance_analyst      IS 'Alliance analyst: pseudonymised warehouse, all members';
COMMENT ON ROLE alliance_member_staff IS 'Member university staff: own university only, masked contact data';
COMMENT ON ROLE alliance_dpo          IS 'Data Protection Officer: personal data and re-identification';
COMMENT ON ROLE alliance_etl          IS 'ETL process: loads staging, integration and warehouse';


-- ---------------------------------------------------------------------
-- 2. LOCK EVERYTHING DOWN FIRST (deny by default)
-- ---------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS reporting;
CREATE SCHEMA IF NOT EXISTS member_access;

REVOKE ALL ON DATABASE alliance_db FROM PUBLIC;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

DO $$
DECLARE s TEXT;
BEGIN
    FOR s IN SELECT nspname FROM pg_namespace
             WHERE nspname LIKE 'stg\_%'
                OR nspname IN ('integration', 'secure', 'dw', 'reporting', 'member_access')
    LOOP
        EXECUTE format('REVOKE ALL ON SCHEMA %I FROM PUBLIC', s);
        EXECUTE format('REVOKE ALL ON ALL TABLES IN SCHEMA %I FROM PUBLIC', s);
        EXECUTE format('REVOKE ALL ON ALL FUNCTIONS IN SCHEMA %I FROM PUBLIC', s);
    END LOOP;
END $$;

REVOKE ALL ON PROCEDURE dw.run_etl() FROM PUBLIC;

GRANT CONNECT ON DATABASE alliance_db
    TO alliance_etl, alliance_dpo, alliance_analyst, alliance_board, alliance_member_staff;


-- ---------------------------------------------------------------------
-- 3. HELPER TABLES IN THE SECURE SCHEMA
-- ---------------------------------------------------------------------

-- Which login belongs to which member university (drives masking + RLS)
CREATE TABLE IF NOT EXISTS secure.staff_university (
    username        NAME    PRIMARY KEY,
    university_code CHAR(3) NOT NULL REFERENCES integration.university (university_code)
);

-- Audit trail of every re-identification (GDPR accountability)
CREATE TABLE IF NOT EXISTS secure.reidentification_log (
    log_id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    requested_by      NAME         NOT NULL DEFAULT current_user,
    requested_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    student_pseudonym CHAR(64)     NOT NULL,
    reason            VARCHAR(200) NOT NULL
);

-- Returns the university of the logged-in staff member.
-- SECURITY DEFINER: runs with the owner's rights, so staff can use it
-- without being able to read secure.staff_university themselves.
CREATE OR REPLACE FUNCTION secure.my_university()
RETURNS CHAR(3)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = secure, pg_temp
AS $$
    SELECT university_code FROM secure.staff_university WHERE username = session_user;
$$;


-- ---------------------------------------------------------------------
-- 4. DATA MASKING (member staff see their own students, contact data masked)
-- Business question: how can a member's student support team contact
-- at-risk students without seeing every detail in the clear?
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW member_access.v_my_students_masked AS
SELECT s.university_code,
       -- same hash as dw.dim_student, computed inline so staff never get
       -- EXECUTE on secure.pseudonymise (they could hash ids 1, 2, 3... themselves)
       encode(sha256(convert_to(s.university_code || '|' || s.source_student_id || '|' || k.secret_salt,
                                'UTF8')), 'hex')            AS student_pseudonym,
       LEFT(s.first_name, 1) || '****'                              AS first_name_masked,
       LEFT(s.last_name, 1)  || '****'                              AS last_name_masked,
       LEFT(s.email, 2) || '****@' || split_part(s.email, '@', 2)  AS email_masked,
       EXTRACT(YEAR FROM s.enrolment_date)::INTEGER                 AS enrolment_year
FROM integration.v_student s
CROSS JOIN secure.pseudonym_key k
WHERE s.university_code = secure.my_university()      -- own university only
  AND NOT EXISTS (SELECT 1 FROM integration.excluded_students x
                  WHERE x.university_code = s.university_code
                    AND x.source_student_id = s.source_student_id);

COMMENT ON VIEW member_access.v_my_students_masked IS
    'Masked student list for member staff: own university only, names and emails masked';


-- ---------------------------------------------------------------------
-- 5. ROW-LEVEL SECURITY on the warehouse
--    Analysts and the DPO see every member; member staff see only their own.
--    (The table owner, who runs the ETL, is not affected by RLS.)
-- ---------------------------------------------------------------------
ALTER TABLE dw.fact_enrolment ENABLE ROW LEVEL SECURITY;
ALTER TABLE dw.dim_student    ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS p_fact_all_members ON dw.fact_enrolment;
DROP POLICY IF EXISTS p_fact_own_member  ON dw.fact_enrolment;
DROP POLICY IF EXISTS p_student_all_members ON dw.dim_student;
DROP POLICY IF EXISTS p_student_own_member  ON dw.dim_student;

CREATE POLICY p_fact_all_members ON dw.fact_enrolment
    FOR SELECT TO alliance_analyst, alliance_dpo, alliance_etl
    USING (true);

CREATE POLICY p_fact_own_member ON dw.fact_enrolment
    FOR SELECT TO alliance_member_staff
    USING (university_key = (SELECT u.university_key FROM dw.dim_university u
                             WHERE u.university_code = secure.my_university()));

CREATE POLICY p_student_all_members ON dw.dim_student
    FOR SELECT TO alliance_analyst, alliance_dpo, alliance_etl
    USING (true);

CREATE POLICY p_student_own_member ON dw.dim_student
    FOR SELECT TO alliance_member_staff
    USING (university_code = secure.my_university());


-- ---------------------------------------------------------------------
-- 6. REPORTING LAYER FOR THE BOARD (aggregates + small-cell suppression)
--    A group with fewer than 5 graded students could reveal one person's
--    grade, so its numbers are hidden (NULL) - a standard anonymisation rule.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW reporting.v_university_term_kpis AS
SELECT u.university_name,
       t.term_code,
       t.term_sort,
       COUNT(*)              AS enrolments,
       SUM(f.is_graded)      AS graded,
       CASE WHEN SUM(f.is_graded) >= 5 THEN ROUND(AVG(f.grade_value), 1) END        AS avg_grade,
       CASE WHEN SUM(f.is_graded) >= 5 THEN ROUND(100.0 * AVG(f.is_pass), 1) END    AS pass_rate_pct,
       CASE WHEN SUM(f.is_graded) >= 5 THEN 'Shown' ELSE 'Suppressed (< 5 graded)' END AS disclosure
FROM dw.fact_enrolment f
JOIN dw.dim_university u USING (university_key)
JOIN dw.dim_term t       USING (term_key)
GROUP BY u.university_name, t.term_code, t.term_sort;

CREATE OR REPLACE VIEW reporting.v_department_kpis AS
SELECT u.university_name,
       m.department_name,
       COUNT(*)              AS enrolments,
       SUM(f.is_graded)      AS graded,
       CASE WHEN SUM(f.is_graded) >= 5 THEN ROUND(AVG(f.grade_value), 1) END        AS avg_grade,
       CASE WHEN SUM(f.is_graded) >= 5 THEN ROUND(100.0 * AVG(f.is_pass), 1) END    AS pass_rate_pct,
       CASE WHEN SUM(f.is_graded) >= 5 THEN 'Shown' ELSE 'Suppressed (< 5 graded)' END AS disclosure
FROM dw.fact_enrolment f
JOIN dw.dim_university u USING (university_key)
JOIN dw.dim_module m     USING (module_key)
GROUP BY u.university_name, m.department_name;


-- ---------------------------------------------------------------------
-- 7. RE-IDENTIFICATION (DPO only, always logged)
-- Business question: a student at risk must be contacted, or a student
-- exercises a GDPR access right - how do we go back from the pseudonym
-- to the real person, safely and with an audit trail?
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION secure.reidentify(p_pseudonym CHAR(64), p_reason VARCHAR(200))
RETURNS TABLE (university_code CHAR(3), source_student_id INTEGER,
               first_name TEXT, last_name TEXT, email TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = secure, integration, pg_temp
AS $$
BEGIN
    IF p_reason IS NULL OR length(trim(p_reason)) < 10 THEN
        RAISE EXCEPTION 'A reason of at least 10 characters is required (GDPR accountability)';
    END IF;

    INSERT INTO secure.reidentification_log (requested_by, student_pseudonym, reason)
    VALUES (session_user, p_pseudonym, p_reason);

    RETURN QUERY
    SELECT s.university_code, s.source_student_id,
           s.first_name::TEXT, s.last_name::TEXT, s.email::TEXT
    FROM integration.v_student s
    WHERE secure.pseudonymise(s.university_code, s.source_student_id) = p_pseudonym;
END;
$$;

REVOKE ALL ON FUNCTION secure.reidentify(CHAR, VARCHAR) FROM PUBLIC;


-- ---------------------------------------------------------------------
-- 8. GRANTS (least privilege)
-- ---------------------------------------------------------------------
-- Board: aggregated KPIs only
GRANT USAGE  ON SCHEMA reporting TO alliance_board;
GRANT SELECT ON ALL TABLES IN SCHEMA reporting TO alliance_board;

-- Analyst: pseudonymised warehouse + reporting (no staging, no integration, no secure)
GRANT USAGE  ON SCHEMA dw, reporting TO alliance_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA dw        TO alliance_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA reporting TO alliance_analyst;
REVOKE SELECT ON dw.etl_rejects FROM alliance_analyst;          -- may hold raw values

-- Member staff: warehouse (filtered by RLS) + their masked student list
GRANT USAGE  ON SCHEMA dw, member_access TO alliance_member_staff;
GRANT SELECT ON dw.fact_enrolment, dw.dim_student, dw.dim_module,
                dw.dim_term, dw.dim_university           TO alliance_member_staff;
GRANT SELECT ON member_access.v_my_students_masked       TO alliance_member_staff;
GRANT USAGE  ON SCHEMA secure                            TO alliance_member_staff;
GRANT EXECUTE ON FUNCTION secure.my_university()         TO alliance_member_staff;

-- DPO: personal data in integration + re-identification + audit logs
GRANT USAGE  ON SCHEMA integration, secure, dw, reporting TO alliance_dpo;
GRANT SELECT ON ALL TABLES IN SCHEMA integration         TO alliance_dpo;
GRANT SELECT ON ALL TABLES IN SCHEMA dw                  TO alliance_dpo;
GRANT SELECT ON secure.reidentification_log, secure.staff_university TO alliance_dpo;
GRANT EXECUTE ON FUNCTION secure.reidentify(CHAR, VARCHAR) TO alliance_dpo;

-- ETL: full access to load the pipeline
DO $$
DECLARE s TEXT;
BEGIN
    FOR s IN SELECT nspname FROM pg_namespace
             WHERE nspname LIKE 'stg\_%' OR nspname IN ('integration', 'secure', 'dw')
    LOOP
        EXECUTE format('GRANT USAGE ON SCHEMA %I TO alliance_etl', s);
        EXECUTE format('GRANT ALL ON ALL TABLES IN SCHEMA %I TO alliance_etl', s);
        EXECUTE format('GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA %I TO alliance_etl', s);
    END LOOP;
END $$;
GRANT EXECUTE ON PROCEDURE dw.run_etl() TO alliance_etl;


-- ---------------------------------------------------------------------
-- 9. DEMO LOGIN USERS (one per role) for the presentation
--    Created WITHOUT a password (NOLOGIN): the tests impersonate them with
--    SET SESSION AUTHORIZATION. To log in as one, set a password yourself:
--    ALTER ROLE board_demo LOGIN PASSWORD '<your own password>';
-- ---------------------------------------------------------------------
DO $$
DECLARE u RECORD;
BEGIN
    FOR u IN SELECT * FROM (VALUES
                ('board_demo',     'alliance_board'),
                ('analyst_demo',   'alliance_analyst'),
                ('dpo_demo',       'alliance_dpo'),
                ('staff_gui_demo', 'alliance_member_staff'),
                ('staff_car_demo', 'alliance_member_staff')) AS v(username, role_name)
    LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = u.username) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', u.username);
        END IF;
        EXECUTE format('GRANT %I TO %I', u.role_name, u.username);
    END LOOP;
END $$;

INSERT INTO secure.staff_university (username, university_code) VALUES
    ('staff_gui_demo', 'GUI'),
    ('staff_car_demo', 'CAR')
ON CONFLICT (username) DO UPDATE SET university_code = EXCLUDED.university_code;

-- Summary: which role can use which schema
SELECT r.rolname AS role_name,
       string_agg(n.nspname, ', ' ORDER BY n.nspname) AS schemas_with_usage
FROM pg_roles r
CROSS JOIN pg_namespace n
WHERE r.rolname LIKE 'alliance\_%'
  AND (n.nspname LIKE 'stg\_%' OR n.nspname IN ('integration','secure','dw','reporting','member_access'))
  AND has_schema_privilege(r.rolname, n.nspname, 'USAGE')
GROUP BY r.rolname
ORDER BY r.rolname;
