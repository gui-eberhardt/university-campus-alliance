-- =====================================================================
-- University Campus Alliance - EXPORT FOR TABLEAU PUBLIC (Part 4: Analyse)
-- Owner: Stephanie
-- Tableau Public cannot connect to PostgreSQL, so each query below is
-- saved as a CSV and loaded into Tableau as a text file.
--
-- How to export in pgAdmin (one query at a time):
--   1. Select ONE query below (highlight it) and press F5
--   2. In the Data Output panel click "Save results to file" (download icon)
--   3. Save it in 05_analysis\csv\ with the file name shown above the query
--
-- Privacy: only pseudonymised data is exported (student_ref = first 10
-- characters of the SHA-256 pseudonym). No names, emails or source ids.
-- Note: Tableau Public publishes to the open internet - with real student
-- data we would publish only the aggregated files (3 and 4).
-- =====================================================================

-- 1. tableau_enrolments.csv  (main data source: one row per enrolment)
SELECT * FROM analysis.v_enrolments
ORDER BY university_code, term_sort, module_title;

-- 2. tableau_student_risk.csv  (one row per student, early-warning signals)
SELECT * FROM analysis.v_student_risk
ORDER BY risk_points DESC, university_code;

-- 3. tableau_module_kpis.csv  (one row per module, weakest first)
SELECT * FROM analysis.v_module_kpis
ORDER BY weakness_rank NULLS LAST, avg_grade;

-- 4. tableau_university_term_kpis.csv  (Board view, small groups suppressed)
SELECT * FROM reporting.v_university_term_kpis
ORDER BY term_sort, university_name;
