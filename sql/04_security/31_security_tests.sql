-- =====================================================================
-- University Campus Alliance - SECURITY TESTS (Part 3)
-- Owner: Mile
-- Run after 30_security.sql, connected as postgres (superuser).
-- Each test logs in as a demo user (SET SESSION AUTHORIZATION), tries
-- to read something, and records whether it was ALLOWED or DENIED.
-- Every line of the result must show test_result = 'PASS'.
-- =====================================================================

DROP TABLE IF EXISTS pg_temp.security_tests;
CREATE TEMP TABLE security_tests (
    test_no      INTEGER,
    login        TEXT,
    attempt      TEXT,
    expected     TEXT,
    actual       TEXT
);

DO $$
DECLARE
    t        RECORD;
    v_rows   BIGINT;
    v_actual TEXT;
BEGIN
    FOR t IN SELECT * FROM (VALUES
        ( 1, 'board_demo',     'SELECT * FROM reporting.v_university_term_kpis', 'ALLOWED'),
        ( 2, 'board_demo',     'SELECT * FROM dw.fact_enrolment',                'DENIED'),
        ( 3, 'board_demo',     'SELECT * FROM integration.v_student',            'DENIED'),
        ( 4, 'analyst_demo',   'SELECT * FROM dw.fact_enrolment',                'ROWS 324'),
        ( 5, 'analyst_demo',   'SELECT * FROM integration.v_student',            'DENIED'),
        ( 6, 'analyst_demo',   'SELECT * FROM secure.pseudonym_key',             'DENIED'),
        ( 7, 'analyst_demo',   'SELECT * FROM stg_guilherme.students',           'DENIED'),
        ( 8, 'analyst_demo',   'SELECT * FROM secure.reidentify(''x'', ''testing access'')', 'DENIED'),
        ( 9, 'staff_gui_demo', 'SELECT * FROM dw.fact_enrolment',                'ROWS 175'),
        (10, 'staff_car_demo', 'SELECT * FROM dw.fact_enrolment',                'ROWS 27'),
        (11, 'staff_gui_demo', 'SELECT * FROM dw.dim_student',                   'ROWS 40'),
        (12, 'staff_gui_demo', 'SELECT * FROM member_access.v_my_students_masked', 'ROWS 40'),
        (13, 'staff_gui_demo', 'SELECT * FROM integration.v_student',            'DENIED'),
        (14, 'staff_gui_demo', 'SELECT * FROM secure.pseudonymise(''GUI'', 1)', 'DENIED'),
        (15, 'dpo_demo',       'SELECT * FROM integration.v_student',            'ROWS 111'),
        (16, 'dpo_demo',       'SELECT * FROM secure.pseudonym_key',             'DENIED'),
        (17, 'dpo_demo',       'SELECT * FROM secure.reidentify((SELECT student_pseudonym FROM dw.dim_student ORDER BY student_key LIMIT 1), ''Security test: student support request'')', 'ROWS 1')
    ) AS v(test_no, login, attempt, expected)
    LOOP
        EXECUTE format('SET SESSION AUTHORIZATION %I', t.login);
        BEGIN
            EXECUTE 'SELECT COUNT(*) FROM (' || t.attempt || ') q' INTO v_rows;
            v_actual := CASE WHEN t.expected LIKE 'ROWS%' THEN 'ROWS ' || v_rows ELSE 'ALLOWED' END;
        EXCEPTION WHEN insufficient_privilege THEN
            v_actual := 'DENIED';
        END;
        RESET SESSION AUTHORIZATION;
        INSERT INTO security_tests VALUES (t.test_no, t.login, t.attempt, t.expected, v_actual);
    END LOOP;
END $$;

SELECT test_no, login, attempt, expected, actual,
       CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS test_result
FROM security_tests
ORDER BY test_no;


-- ---------------------------------------------------------------------
-- DEMOS for the presentation (screenshots)
-- ---------------------------------------------------------------------

-- Demo 1: what Guilherme University's staff see (masked, own students only)
SET SESSION AUTHORIZATION staff_gui_demo;
SELECT * FROM member_access.v_my_students_masked ORDER BY enrolment_year LIMIT 5;
RESET SESSION AUTHORIZATION;

-- Demo 2: what the Board sees (aggregates; small groups suppressed)
SET SESSION AUTHORIZATION board_demo;
SELECT * FROM reporting.v_university_term_kpis ORDER BY term_sort, university_name;
RESET SESSION AUTHORIZATION;

-- Demo 3: what the analyst sees in dim_student (pseudonyms only)
SET SESSION AUTHORIZATION analyst_demo;
SELECT * FROM dw.dim_student ORDER BY student_key LIMIT 5;
RESET SESSION AUTHORIZATION;

-- Demo 4: the re-identification audit trail (who, when, why)
SELECT log_id, requested_by, requested_at, LEFT(student_pseudonym, 12) || '...' AS pseudonym, reason
FROM secure.reidentification_log
ORDER BY log_id DESC;
