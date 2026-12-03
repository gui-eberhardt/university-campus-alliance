-- =====================================================================
-- University Campus Alliance - Advanced privacy: k-anonymity
-- Owner: Mile
-- Run after 30_security.sql (as the owner / postgres).
--
-- k-anonymity: every person must be indistinguishable from at least k-1
-- others on the quasi-identifiers (attributes that are not names but
-- could single someone out when combined, e.g. university + intake year).
-- The alliance target is k >= 5, the same threshold as our small-cell
-- suppression in the reporting views.
-- =====================================================================

-- 1. Measure k on the student dimension as it is today
--    Quasi-identifiers: university_code, enrolment_year
SELECT university_code, enrolment_year, COUNT(*) AS students_in_group
FROM dw.dim_student
GROUP BY university_code, enrolment_year
ORDER BY students_in_group, university_code;

SELECT MIN(students_in_group) AS k_today
FROM (SELECT COUNT(*) AS students_in_group
      FROM dw.dim_student
      GROUP BY university_code, enrolment_year) g;          -- result: k = 4

-- 2. Why the Board never gets row-level data: each extra quasi-identifier
--    makes groups smaller (k falls towards 1 = a unique, re-identifiable person)
SELECT 'university' AS quasi_identifiers,
       MIN(n) AS k FROM (SELECT COUNT(*) n FROM dw.dim_student GROUP BY university_code) a
UNION ALL
SELECT 'university + enrolment year',
       MIN(n) FROM (SELECT COUNT(*) n FROM dw.dim_student GROUP BY university_code, enrolment_year) b
UNION ALL
SELECT 'university + enrolment year + module',
       MIN(n) FROM (SELECT COUNT(DISTINCT f.student_key) n
                    FROM dw.fact_enrolment f JOIN dw.dim_student s USING (student_key)
                    GROUP BY s.university_code, s.enrolment_year, f.module_key) c;

-- 3. Fix by generalisation: a k-anonymous view of the student population.
--    If any intake-year group of a university has fewer than 5 students,
--    the year is generalised to 'All years' for that whole university.
CREATE OR REPLACE VIEW reporting.v_student_population_k5 AS
WITH groups AS (
    SELECT university_code, enrolment_year, COUNT(*) AS n
    FROM dw.dim_student
    GROUP BY university_code, enrolment_year
), uni AS (
    SELECT university_code, MIN(n) AS smallest_group
    FROM groups
    GROUP BY university_code
)
SELECT s.university_code,
       CASE WHEN u.smallest_group >= 5 AND s.enrolment_year IS NOT NULL
            THEN s.enrolment_year::TEXT
            ELSE 'All years' END          AS enrolment_year,
       COUNT(*)                           AS students
FROM dw.dim_student s
JOIN uni u USING (university_code)
GROUP BY 1, 2;

GRANT SELECT ON reporting.v_student_population_k5 TO alliance_board, alliance_analyst, alliance_dpo;

-- 4. Proof: k after generalisation (target >= 5)
SELECT MIN(students) AS k_after_generalisation,
       CASE WHEN MIN(students) >= 5 THEN 'PASS: k >= 5' ELSE 'FAIL' END AS result
FROM reporting.v_student_population_k5;

SELECT * FROM reporting.v_student_population_k5 ORDER BY university_code, enrolment_year;
