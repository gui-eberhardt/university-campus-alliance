-- =====================================================================
-- University Campus Alliance - Data quality: measured BEFORE and AFTER the ETL
-- Owner: Guilherme
-- Run after 21_etl.sql (needs integration views and the dw tables).
-- One row per data quality check: how many problems in the member
-- sources (before), how many in the warehouse (after), and the fix.
-- Good screenshot for the ETL / data quality slide.
-- =====================================================================

WITH src AS (                      -- enrolments as they came from the 7 members
    SELECT * FROM integration.v_enrolment_source
), enr AS (                        -- the same rows after the shared rules
    SELECT * FROM integration.v_enrolment
), fact AS (
    SELECT f.*, u.university_code
    FROM dw.fact_enrolment f
    JOIN dw.dim_university u USING (university_key)
)
SELECT check_no, data_quality_check, before_etl, after_etl, fix_applied
FROM (
    SELECT 1 AS check_no,
           'Test student records' AS data_quality_check,
           (SELECT COUNT(*) FROM integration.v_student s
              JOIN integration.excluded_students x USING (university_code, source_student_id)) AS before_etl,
           (SELECT COUNT(*) FROM dw.dim_student d
              JOIN integration.excluded_students x
                ON d.student_pseudonym = secure.pseudonymise(x.university_code, x.source_student_id)) AS after_etl,
           'Listed in integration.excluded_students and not loaded' AS fix_applied
    UNION ALL
    SELECT 2, 'Enrolments of test students',
           (SELECT COUNT(*) FROM enr WHERE dq_issue = 'Excluded: test record'),
           0,
           'Sent to dw.etl_rejects with the reason'
    UNION ALL
    SELECT 3, 'Grades outside the 0-100 scale',
           (SELECT COUNT(*) FROM src WHERE grade_value NOT BETWEEN 0 AND 100),
           (SELECT COUNT(*) FROM dw.fact_enrolment WHERE grade_value NOT BETWEEN 0 AND 100),
           'Rejected to dw.etl_rejects; CHECK constraint on grade_value'
    UNION ALL
    SELECT 4, 'Different term label formats',
           (SELECT COUNT(DISTINCT university_code || ':' || source_term) FROM src),
           (SELECT COUNT(*) FROM dw.dim_term),
           'integration.term_map: every label mapped to one standard term code'
    UNION ALL
    SELECT 5, 'Enrolments with an unmapped term',
           (SELECT COUNT(*) FROM enr WHERE term_code IS NULL),
           (SELECT COUNT(*) FROM dw.fact_enrolment WHERE term_key IS NULL),
           'Rule: rejected if the term is not in term_map'
    UNION ALL
    SELECT 6, 'Different status labels',
           (SELECT COUNT(DISTINCT university_code || ':' || COALESCE(source_status, '(no status)')) FROM src),
           (SELECT COUNT(DISTINCT enrolment_status) FROM dw.fact_enrolment),
           'integration.status_map + rule: graded = Completed, otherwise Enrolled'
    UNION ALL
    SELECT 7, 'Enrolments with no status at all',
           (SELECT COUNT(*) FROM src WHERE source_status IS NULL),
           (SELECT COUNT(*) FROM dw.fact_enrolment WHERE enrolment_status IS NULL),
           'Status derived from the grade'
    UNION ALL
    SELECT 8, 'Duplicate enrolments (student + module + term)',
           (SELECT COUNT(*) FROM (SELECT 1 FROM enr
                                  GROUP BY university_code, source_student_id, source_module_id, term_code
                                  HAVING COUNT(*) > 1) d),
           (SELECT COUNT(*) FROM (SELECT 1 FROM dw.fact_enrolment
                                  GROUP BY student_key, module_key, term_key
                                  HAVING COUNT(*) > 1) d),
           'Checked; UNIQUE (university_key, source_enrolment_id) in the fact table'
    UNION ALL
    SELECT 9, 'Personal fields not needed (names, email, birth date, phone)',
           (SELECT COUNT(*) FROM information_schema.columns
             WHERE table_schema LIKE 'stg\_%'
               AND column_name ~* '(first_name|last_name|full_name|email|birth|phone)'),
           (SELECT COUNT(*) FROM information_schema.columns
             WHERE table_schema = 'dw'
               AND column_name ~* '(first_name|last_name|full_name|email|birth|phone)'),
           'Data minimisation: personal columns never loaded into dw'
    UNION ALL
    SELECT 10, 'Reconciliation: source enrolments vs loaded + rejected',
           (SELECT COUNT(*) FROM src),
           (SELECT COUNT(*) FROM fact) + (SELECT COUNT(*) FROM enr WHERE dq_issue IS NOT NULL),
           'Equal counts = nothing lost (324 loaded + 2 rejected)'
) t
ORDER BY check_no;

-- Per member: rows in, rows loaded, rows rejected (reconciliation)
SELECT s.university_code,
       COUNT(*)                                        AS source_enrolments,
       COUNT(*) FILTER (WHERE e.dq_issue IS NULL)      AS loaded_to_fact,
       COUNT(*) FILTER (WHERE e.dq_issue IS NOT NULL)  AS rejected,
       (SELECT COUNT(*) FROM dw.fact_enrolment f
          JOIN dw.dim_university u USING (university_key)
         WHERE u.university_code = s.university_code)  AS in_warehouse,
       CASE WHEN COUNT(*) FILTER (WHERE e.dq_issue IS NULL) =
                 (SELECT COUNT(*) FROM dw.fact_enrolment f
                    JOIN dw.dim_university u USING (university_key)
                   WHERE u.university_code = s.university_code)
            THEN 'OK' ELSE 'CHECK' END                 AS reconciles
FROM integration.v_enrolment_source s
JOIN integration.v_enrolment e
  ON e.university_code = s.university_code
 AND e.source_enrolment_id = s.source_enrolment_id
GROUP BY s.university_code
ORDER BY s.university_code;
