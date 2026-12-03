-- =====================================================================
-- University Campus Alliance - INTEGRATION CHECKS
-- Owner: Carolina
-- Run after 10_integration.sql. Each query answers one question.
-- =====================================================================

-- 1. Did every enrolment from staging reach the integration view?
--    (no rows lost in the joins)  -> every line must show 'OK'
WITH staging AS (
    SELECT 'GUI' AS university_code, COUNT(*) AS staging_rows FROM stg_guilherme.registrations
    UNION ALL SELECT 'ROB', COUNT(*) FROM stg_roberto.registration
    UNION ALL SELECT 'CAR', COUNT(*) FROM stg_carolina.registration
    UNION ALL SELECT 'STE', COUNT(*) FROM stg_stephanie.student_group_registrations
    UNION ALL SELECT 'MIL', COUNT(*) FROM stg_mile.student_group_registrations
    UNION ALL SELECT 'ROG', COUNT(*) FROM stg_rogelio.registrations
    UNION ALL SELECT 'OSC', COUNT(*) FROM stg_oscar.enrollments
),
integrated AS (
    SELECT university_code, COUNT(*) AS integrated_rows
    FROM integration.v_enrolment
    GROUP BY university_code
)
SELECT s.university_code, s.staging_rows, i.integrated_rows,
       CASE WHEN s.staging_rows = i.integrated_rows THEN 'OK' ELSE 'CHECK' END AS status
FROM staging s
JOIN integrated i USING (university_code)
ORDER BY s.university_code;

-- 2. How do the 7 term formats map to the standard term_code?
SELECT university_code, source_term, term_code,
       COUNT(*)               AS enrolments,
       MIN(registration_date) AS first_registration,
       MAX(registration_date) AS last_registration
FROM integration.v_enrolment
GROUP BY university_code, source_term, term_code
ORDER BY term_code, university_code;

-- 3. Which rows are excluded or rejected, and why?
SELECT university_code, source_enrolment_id, source_student_id,
       module_title, grade_value, dq_issue
FROM integration.v_enrolment
WHERE dq_issue IS NOT NULL
ORDER BY university_code, source_enrolment_id;

-- 4. Alliance overview after integration (valid rows only)
SELECT u.university_code,
       u.university_name,
       COUNT(DISTINCT e.source_student_id)          AS students,
       COUNT(*)                                      AS enrolments,
       COUNT(e.grade_value)                          AS graded,
       ROUND(AVG(e.grade_value), 1)                  AS avg_grade,
       COUNT(*) FILTER (WHERE e.grade_value < 40)    AS fails,
       COUNT(*) FILTER (WHERE e.enrolment_status = 'Withdrawn') AS withdrawn
FROM integration.university u
JOIN integration.v_enrolment e ON e.university_code = u.university_code
WHERE e.dq_issue IS NULL
GROUP BY u.university_code, u.university_name
ORDER BY u.university_code;

-- 5. The shared data dictionary (export this result for the slides / data pack)
SELECT * FROM integration.data_dictionary ORDER BY entity, attribute;
