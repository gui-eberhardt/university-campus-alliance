-- =====================================================================
-- University Campus Alliance - WAREHOUSE CHECKS
-- Owner: Guilherme
-- Run after 21_etl.sql. Each query answers one question.
-- =====================================================================

-- 1. Reconciliation: does every source enrolment end up either in the
--    fact table or in the rejects table? (nothing lost) -> all 'OK'
WITH source AS (
    SELECT university_code, COUNT(*) AS source_rows
    FROM integration.v_enrolment GROUP BY university_code
),
loaded AS (
    SELECT u.university_code, COUNT(*) AS fact_rows
    FROM dw.fact_enrolment f JOIN dw.dim_university u USING (university_key)
    GROUP BY u.university_code
),
rejected AS (
    SELECT university_code, COUNT(*) AS rejected_rows
    FROM dw.etl_rejects
    WHERE run_id = (SELECT MAX(run_id) FROM dw.etl_run_log)
    GROUP BY university_code
)
SELECT s.university_code, s.source_rows,
       COALESCE(l.fact_rows, 0)     AS fact_rows,
       COALESCE(r.rejected_rows, 0) AS rejected_rows,
       CASE WHEN s.source_rows = COALESCE(l.fact_rows,0) + COALESCE(r.rejected_rows,0)
            THEN 'OK' ELSE 'CHECK' END AS status
FROM source s
LEFT JOIN loaded l   USING (university_code)
LEFT JOIN rejected r USING (university_code)
ORDER BY s.university_code;

-- 2. Size of each table in the star schema
SELECT 'dim_university' AS table_name, COUNT(*) AS rows FROM dw.dim_university
UNION ALL SELECT 'dim_term',       COUNT(*) FROM dw.dim_term
UNION ALL SELECT 'dim_module',     COUNT(*) FROM dw.dim_module
UNION ALL SELECT 'dim_student',    COUNT(*) FROM dw.dim_student
UNION ALL SELECT 'fact_enrolment', COUNT(*) FROM dw.fact_enrolment;

-- 3. Privacy check: the warehouse holds no names or emails
--    (expected: no rows)
SELECT table_name, column_name
FROM information_schema.columns
WHERE table_schema = 'dw'
  AND column_name ~ '(first_name|last_name|email|phone|birth)';

-- 4. First Board view: grades by university (graded enrolments only)
-- Business question: where are grades weakest across the alliance?
SELECT u.university_name,
       COUNT(*)                                    AS graded_enrolments,
       ROUND(AVG(f.grade_value), 1)                AS avg_grade,
       ROUND(100.0 * AVG(f.is_pass), 1)            AS pass_rate_pct,
       COUNT(*) FILTER (WHERE f.grade_band = 'First') AS firsts,
       COUNT(*) FILTER (WHERE f.grade_band = 'Fail')  AS fails
FROM dw.fact_enrolment f
JOIN dw.dim_university u USING (university_key)
WHERE f.is_graded = 1
GROUP BY u.university_name
ORDER BY avg_grade;

-- 5. Grades by term across the alliance (uses dim_term order)
SELECT t.term_code,
       COUNT(*)                          AS enrolments,
       SUM(f.is_graded)                  AS graded,
       ROUND(AVG(f.grade_value), 1)      AS avg_grade
FROM dw.fact_enrolment f
JOIN dw.dim_term t USING (term_key)
GROUP BY t.term_code, t.term_sort
ORDER BY t.term_sort;

-- 6. ETL history
SELECT * FROM dw.etl_run_log ORDER BY run_id;
SELECT * FROM dw.etl_rejects ORDER BY run_id, university_code;
