-- =====================================================================
-- University Campus Alliance - ANALYSIS LAYER (Part 4: Analyse)
-- Owner: Stephanie
-- Database : alliance_db        Schema : analysis
-- Run after: 04_security/30_security.sql
--
-- Board question (Card B - Student Success Early Warning):
--   "Where are grades weakest, and which signals flag students at risk?"
--
-- Views (each one becomes a CSV for Tableau Public):
--   analysis.v_enrolments    one row per enrolment, flat (main Tableau source)
--   analysis.v_student_risk  one row per student, with risk signals + level
--   analysis.v_module_kpis   one row per module, weakest modules first
--
-- Tableau Public cannot connect to PostgreSQL, so we export these views
-- to CSV (41_export_csv.sql). Only pseudonymised data leaves the database.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS analysis CASCADE;
CREATE SCHEMA analysis;
COMMENT ON SCHEMA analysis IS 'Analysis views for the Card B dashboard (pseudonymised)';


-- ---------------------------------------------------------------------
-- 0. Subject area: a CONFORMED classification of departments
-- Every member names departments differently ("Business", "School of
-- Business", "Business Administration"...), so we cannot compare them
-- across the alliance. This mapping groups them into 5 shared areas.
-- ---------------------------------------------------------------------
CREATE TABLE analysis.subject_area_map (
    university_code CHAR(3)      NOT NULL,
    department_name VARCHAR(100) NOT NULL,
    subject_area    VARCHAR(30)  NOT NULL,
    PRIMARY KEY (university_code, department_name)
);

INSERT INTO analysis.subject_area_map VALUES
('CAR', 'Business Administration',                'Business'),
('GUI', 'School of Business',                     'Business'),
('GUI', 'School of Marketing and Communications', 'Business'),
('OSC', 'Business',                               'Business'),
('ROB', 'Business',                               'Business'),
('ROG', 'Business',                               'Business'),
('STE', 'School of Business and Finance',         'Business'),
('CAR', 'Computer Science',                       'Computing'),
('GUI', 'School of Computing',                    'Computing'),
('MIL', 'Technical Studies',                      'Computing'),
('OSC', 'Computing',                              'Computing'),
('ROB', 'Computing',                              'Computing'),
('ROG', 'Computer Science',                       'Computing'),
('STE', 'School of Computing and Data',           'Computing'),
('CAR', 'Mathematics',                            'Maths & Science'),
('ROB', 'Science',                                'Maths & Science'),
('ROG', 'Mathematics',                            'Maths & Science'),
('MIL', 'Medical Sciences',                       'Health'),
('MIL', 'Social Sciences',                        'Arts & Social Sciences'),
('ROB', 'Design',                                 'Arts & Social Sciences'),
('STE', 'School of Arts and Humanities',          'Arts & Social Sciences');


-- ---------------------------------------------------------------------
-- 1. Flat enrolment table (star schema joined back into one wide table)
-- Business question: how do grades vary by university, department,
-- module and term across the whole alliance?
-- ---------------------------------------------------------------------
CREATE VIEW analysis.v_enrolments AS
SELECT u.university_code,
       u.university_name,
       m.department_name,
       COALESCE(sa.subject_area, 'Other') AS subject_area,
       m.course_title,
       COALESCE(m.module_code, '-') AS module_code,
       m.module_title,
       t.term_code,
       t.academic_year,
       t.semester_name,
       t.term_sort,
       LEFT(s.student_pseudonym, 10) AS student_ref,        -- short pseudonym, enough to count students
       f.enrolment_status,
       f.is_graded,
       f.grade_value,
       f.is_pass,
       f.grade_band,
       CASE WHEN f.grade_value < 40 THEN 1 ELSE 0 END                   AS is_fail,
       CASE WHEN f.grade_value >= 40 AND f.grade_value < 50 THEN 1 ELSE 0 END AS is_borderline,
       CASE WHEN f.enrolment_status = 'Withdrawn' THEN 1 ELSE 0 END     AS is_withdrawn
FROM dw.fact_enrolment f
JOIN dw.dim_university u USING (university_key)
JOIN dw.dim_module m     USING (module_key)
JOIN dw.dim_term t       USING (term_key)
JOIN dw.dim_student s    USING (student_key)
LEFT JOIN analysis.subject_area_map sa
       ON sa.university_code = u.university_code AND sa.department_name = m.department_name;


-- ---------------------------------------------------------------------
-- 2. Student risk (early-warning signals)
-- Business question: which students show signals of being at risk?
--
-- Signals and points (agreed alliance rule):
--   each failed module (grade < 40) ............................ +2
--   each borderline module (40-49) ............................. +1
--   each withdrawal ............................................ +1
--   average 10+ points below OWN university's average ......... +1
--     (relative signal: grading levels differ between members,
--      avg 69 at one member vs 85 at another, so an absolute
--      threshold alone would only ever flag one university)
-- Risk level: High >= 3 points | Medium 1-2 | Low 0
-- ---------------------------------------------------------------------
CREATE VIEW analysis.v_student_risk AS
WITH per_student AS (
    SELECT university_code,
           university_name,
           student_ref,
           COUNT(*)                         AS enrolments,
           SUM(is_graded)                   AS graded,
           ROUND(AVG(grade_value), 1)       AS avg_grade,
           MIN(grade_value)                 AS lowest_grade,
           SUM(is_fail)                     AS fails,
           SUM(is_borderline)               AS borderline,
           SUM(is_withdrawn)                AS withdrawals
    FROM analysis.v_enrolments
    GROUP BY university_code, university_name, student_ref
),
uni_avg AS (
    SELECT university_code, ROUND(AVG(grade_value), 1) AS university_avg
    FROM analysis.v_enrolments
    GROUP BY university_code
),
scored AS (
    SELECT p.*,
           ua.university_avg,
           p.avg_grade - ua.university_avg AS gap_to_university_avg,
           2 * p.fails
           + p.borderline
           + p.withdrawals
           + CASE WHEN p.avg_grade <= ua.university_avg - 10 THEN 1 ELSE 0 END AS risk_points
    FROM per_student p
    JOIN uni_avg ua USING (university_code)
)
SELECT *,
       CASE WHEN risk_points >= 3 THEN 'High'
            WHEN risk_points >= 1 THEN 'Medium'
            ELSE 'Low' END AS risk_level,
       CONCAT_WS(', ',
           CASE WHEN fails > 0       THEN fails || ' failed' END,
           CASE WHEN borderline > 0  THEN borderline || ' borderline' END,
           CASE WHEN withdrawals > 0 THEN withdrawals || ' withdrawn' END,
           CASE WHEN avg_grade <= university_avg - 10 THEN 'avg 10+ below own university' END
       ) AS risk_signals
FROM scored;


-- ---------------------------------------------------------------------
-- 3. Module KPIs (where are grades weakest?)
-- Business question: which modules have the lowest grades and pass
-- rates across the alliance?  (modules with < 5 graded are flagged,
-- so the Board does not over-react to one student's mark)
-- ---------------------------------------------------------------------
CREATE VIEW analysis.v_module_kpis AS
SELECT university_code,
       university_name,
       department_name,
       subject_area,
       module_code,
       module_title,
       COUNT(*)                                   AS enrolments,
       SUM(is_graded)                             AS graded,
       ROUND(AVG(grade_value), 1)                 AS avg_grade,
       ROUND(100.0 * AVG(is_pass), 1)             AS pass_rate_pct,
       SUM(is_fail)                               AS fails,
       SUM(is_withdrawn)                          AS withdrawals,
       CASE WHEN SUM(is_graded) >= 5 THEN 'Reliable' ELSE 'Small sample (< 5 graded)' END AS sample_size,
       CASE WHEN SUM(is_graded) >= 5
            THEN RANK() OVER (PARTITION BY SUM(is_graded) >= 5 ORDER BY AVG(grade_value) ASC)
       END AS weakness_rank                       -- ranked among reliable modules only
FROM analysis.v_enrolments
GROUP BY university_code, university_name, department_name, subject_area, module_code, module_title;


-- ---------------------------------------------------------------------
-- 4. Access: analysts only (the Board keeps using reporting.*)
-- ---------------------------------------------------------------------
REVOKE ALL ON SCHEMA analysis FROM PUBLIC;
GRANT USAGE  ON SCHEMA analysis TO alliance_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA analysis TO alliance_analyst;

COMMIT;
