-- =====================================================================
-- University Campus Alliance - INTEGRATION LAYER (Part 1: Integrate)
-- Owner: Carolina (each member mapped their own database)
-- Database : alliance_db        Schema : integration
-- Run after: 01_staging (all 7 stg_ schemas loaded)
--
-- What this script does
--   1. Shared data dictionary  -> integration.data_dictionary
--   2. Member register         -> integration.university
--   3. Source-to-target map    -> integration.source_mapping
--   4. Clash resolution tables -> integration.term_map, integration.status_map,
--                                 integration.excluded_students
--   5. Standardised views      -> integration.v_student, integration.v_enrolment
--      (7 different source models -> 1 common model, via UNION ALL)
--
-- Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS integration CASCADE;
CREATE SCHEMA integration;
COMMENT ON SCHEMA integration IS
    'Shared data dictionary, mapping tables and standardised views over the 7 staging schemas';


-- =====================================================================
-- 1. SHARED DATA DICTIONARY
-- Business question: what does each field in the alliance model mean,
-- and which standard must every member's data follow?
-- =====================================================================

CREATE TABLE integration.data_dictionary (
    entity          VARCHAR(30)  NOT NULL,
    attribute       VARCHAR(40)  NOT NULL,
    data_type       VARCHAR(30)  NOT NULL,
    description     VARCHAR(200) NOT NULL,
    alliance_rule   VARCHAR(250) NOT NULL,
    PRIMARY KEY (entity, attribute)
);

INSERT INTO integration.data_dictionary VALUES
('university', 'university_code',   'CHAR(3)',       'Short code of the member university',                         'Unique, upper case, assigned by the alliance (e.g. GUI)'),
('university', 'university_name',   'VARCHAR(100)',  'Display name of the member university',                       'One row per member'),
('student',    'source_student_id', 'INTEGER',       'Student id in the member''s own database',                    'Only unique inside one university: always use with university_code'),
('student',    'student_key',       'CHAR(64)',      'Pseudonymised student identifier',                            'SHA-256 of university_code + source_student_id + secret salt (Part 3)'),
('student',    'first_name',        'VARCHAR(100)',  'Student first name (personal data)',                          'Staging/integration only; never copied to the warehouse'),
('student',    'last_name',         'VARCHAR(100)',  'Student last name (personal data)',                           'Staging/integration only; never copied to the warehouse'),
('student',    'email',             'VARCHAR(120)',  'Student email (personal data)',                               'Staging/integration only; never copied to the warehouse'),
('student',    'enrolment_date',    'DATE',          'Date the student joined the university',                      'Timestamps cut to DATE; NULL when the member does not record it'),
('module',     'module_code',       'VARCHAR(20)',   'Module code',                                                 'NULL allowed: 3 members have no module codes'),
('module',     'module_title',      'VARCHAR(150)',  'Module name',                                                 'Trimmed text'),
('module',     'module_credits',    'INTEGER',       'Credits of the module',                                       'Only where recorded at module level; not comparable across members'),
('course',     'course_code',       'VARCHAR(20)',   'Course / programme code',                                     'NULL allowed: 3 members have no course codes'),
('course',     'course_title',      'VARCHAR(150)',  'Course / programme name (Carolina: "subject")',               'Trimmed text'),
('department', 'department_name',   'VARCHAR(100)',  'Academic department or school',                              'Trimmed text'),
('term',       'term_code',         'VARCHAR(15)',   'Standard academic term',                                      'Format YYYY-YY S1 | S2 | SU (Irish academic year, Sept to Aug), e.g. 2025-26 S1'),
('term',       'academic_year',     'CHAR(7)',       'Academic year',                                               'Format YYYY-YY, e.g. 2025-26'),
('term',       'semester',          'CHAR(2)',       'Semester inside the academic year',                           'S1 = Sep-Dec, S2 = Jan-May, SU = summer'),
('enrolment',  'source_enrolment_id','VARCHAR(30)',  'Registration id in the member''s database',                   'Text; Oscar has no id, so student_id-group_id is used'),
('enrolment',  'registration_date', 'DATE',          'Date the student registered in the class group',             'DATE'),
('enrolment',  'enrolment_status',  'VARCHAR(10)',   'Standard status of the registration',                         'Enrolled | Completed | Withdrawn (mapped in status_map; derived from grade when missing)'),
('grade',      'grade_value',       'NUMERIC(5,2)',  'Final mark of the registration',                              '0 to 100; values outside the range are rejected; NULL = not graded yet'),
('grade',      'is_pass',           'BOOLEAN',       'Pass flag',                                                   'TRUE when grade_value >= 40 (Irish pass mark)'),
('grade',      'grade_band',        'VARCHAR(10)',   'Irish honours classification',                                'First >=70 | 2:1 >=60 | 2:2 >=50 | Pass >=40 | Fail <40');


-- =====================================================================
-- 2. MEMBER REGISTER (becomes dim_university in the warehouse)
-- TODO: replace university_name with each member's real university name.
-- =====================================================================

CREATE TABLE integration.university (
    university_code CHAR(3)      PRIMARY KEY,
    university_name VARCHAR(100) NOT NULL,
    member_name     VARCHAR(30)  NOT NULL,
    source_schema   VARCHAR(30)  NOT NULL UNIQUE,
    grade_scale     VARCHAR(20)  NOT NULL,
    term_format     VARCHAR(60)  NOT NULL
);

INSERT INTO integration.university VALUES
('GUI', 'Guilherme University', 'Guilherme', 'stg_guilherme', '0-100 numeric', 'Period table: "2025-26 Semester 1"'),
('ROB', 'Roberto University',   'Roberto',   'stg_roberto',   '0-100 numeric', 'Text on group: "2025-S1" (S1 = autumn)'),
('CAR', 'Carolina University',  'Carolina',  'stg_carolina',  '0-100 numeric', 'Text on group: "2025-2" (2 = second half of the year)'),
('STE', 'Stephanie University', 'Stephanie', 'stg_stephanie', '0-100 integer', 'Text on group: "AUT26" / "SPR27" / "SUM27"'),
('MIL', 'Mile University',      'Mile',      'stg_mile',      '0-100 numeric', 'Period table on module: "Semester 1" + 2026'),
('ROG', 'Rogelio University',   'Rogelio',   'stg_rogelio',   '0-100 numeric', 'Text on group: "2026-1" (1 = first half of the year)'),
('OSC', 'Oscar University',     'Oscar',     'stg_oscar',     '0-100 numeric', 'Period table on enrolment: "Autumn 2026"');


-- =====================================================================
-- 3. SOURCE-TO-TARGET MAPPING
-- Business question: where does each standard field come from in each
-- member's database? (Each member checks and presents their own rows.)
-- =====================================================================

CREATE TABLE integration.source_mapping (
    university_code CHAR(3)      NOT NULL REFERENCES integration.university,
    entity          VARCHAR(30)  NOT NULL,
    source_table    VARCHAR(40)  NOT NULL,
    source_columns  VARCHAR(120) NOT NULL,
    transformation  VARCHAR(200) NOT NULL,
    PRIMARY KEY (university_code, entity)
);

INSERT INTO integration.source_mapping VALUES
-- Guilherme
('GUI','student',   'students',                    'student_id, first_name, last_name, email, enrollment_date', 'Direct'),
('GUI','enrolment', 'registrations',               'registration_id, registration_date, status',               'Status mapped: Registered->Enrolled, Dropped->Withdrawn'),
('GUI','grade',     'grades',                      'grade_value, grade_date',                                  'Separate 1:1 table, LEFT JOIN on registration_id'),
('GUI','module',    'modules',                     'module_code, title',                                       'title -> module_title'),
('GUI','course',    'courses',                     'course_code, title',                                       'title -> course_title'),
('GUI','department','departments',                 'department_name',                                          'Direct'),
('GUI','term',      'registration_periods',        'semester (via class_groups.period_id)',                    '"2025-26 Semester 1" -> 2025-26 S1'),
-- Roberto
('ROB','student',   'student',                     'student_id, first_name, last_name, email, enrollment_date', 'Singular table name'),
('ROB','enrolment', 'registration',                'registration_id, registration_date',                       'No status column: derived from grade'),
('ROB','grade',     'registration',                'grade',                                                    'Grade stored on the registration'),
('ROB','module',    'module',                      'module_name',                                              'No module code; hours ignored (not credits)'),
('ROB','course',    'course',                      'title',                                                    'No course code'),
('ROB','department','department',                  'dept_name',                                                'dept_name -> department_name'),
('ROB','term',      'class_group',                 'semester',                                                 '"2025-S1" -> 2025-26 S1; "2025-S2" -> 2025-26 S2'),
-- Carolina
('CAR','student',   'student',                     'student_id, first_name, last_name, email_address, enrollment_date', 'email_address -> email; date_birth not used (data minimisation)'),
('CAR','enrolment', 'registration',                'registration_id, start_date',                              'start_date -> registration_date; status derived from grade'),
('CAR','grade',     'registration',                'grade',                                                    'Grade stored on the registration'),
('CAR','module',    'modules',                     'modules_id, title',                                        'No module code'),
('CAR','course',    'subject',                     'subject_title, credits',                                   '"subject" is the course level -> course_title'),
('CAR','department','department',                  'department_name',                                          'Direct'),
('CAR','term',      'group_class',                 'semester',                                                 '"2025-2" (Aug-Dec 2025) -> 2025-26 S1; "2026-1" -> 2025-26 S2'),
-- Stephanie
('STE','student',   'students',                    'student_id, first_name, last_name, email, enrollment_date', 'Direct'),
('STE','enrolment', 'student_group_registrations', 'registration_id, registration_date, status',               'Status mapped: Active/Registered->Enrolled'),
('STE','grade',     'grades',                      'grade_value (INTEGER), grade_date',                        'INTEGER cast to NUMERIC(5,2)'),
('STE','module',    'modules',                     'module_code, module_name',                                 'module_name -> module_title'),
('STE','course',    'courses',                     'course_code, title',                                       'Direct'),
('STE','department','departments',                 'department_name',                                          'Direct'),
('STE','term',      'class_groups',                'semester',                                                 '"AUT26" -> 2026-27 S1; "SPR27" -> 2026-27 S2; "SUM27" -> 2026-27 SU'),
-- Mile
('MIL','student',   'students',                    'student_id, student_firstname, student_lastname, email, enrolled_date', 'Renamed columns; TIMESTAMP cut to DATE; phone_number not used'),
('MIL','enrolment', 'student_group_registrations', 'registration_id, registration_date, status',               'Status mapped: active->Enrolled, cancelled->Withdrawn; result_status ignored (always "pending")'),
('MIL','grade',     'student_group_registrations', 'grade',                                                    'Grade stored on the registration'),
('MIL','module',    'modules',                     'module_code, module_name, credits',                        'Module-level credits kept'),
('MIL','course',    'courses (via periods)',       'course_code, course_name',                                 'Module -> period -> course'),
('MIL','department','departments',                 'department_name',                                          'Direct'),
('MIL','term',      'periods',                     'period_name, academic_year (via modules.period_id)',       '"Semester 1" + 2026 -> 2026-27 S1'),
-- Rogelio
('ROG','student',   'students',                    'student_id, first_name, last_name, email, enrollment_date', 'Direct'),
('ROG','enrolment', 'registrations',               'registration_id, registration_date',                       'No status column: derived from grade'),
('ROG','grade',     'registrations',               'grade',                                                    'Grade stored on the registration'),
('ROG','module',    'modules',                     'module_code, title, credits',                              'Module-level credits kept'),
('ROG','course',    'courses',                     'course_code, title',                                       'Direct'),
('ROG','department','departments',                 'department_name',                                          'Direct'),
('ROG','term',      'class_groups',                'semester',                                                 '"2026-1" (Jan-Jun) -> 2025-26 S2; "2026-2" -> 2026-27 S1'),
-- Oscar
('OSC','student',   'students',                    'student_id, first_name, last_name, email',                 'No enrolment date (NULL)'),
('OSC','enrolment', 'enrollments',                 'student_id + group_id, enrollment_date',                   'No surrogate id: composite key used as source_enrolment_id'),
('OSC','grade',     'enrollments',                 'grade',                                                    'Grade 150 rejected (out of range)'),
('OSC','module',    'modules',                     'module_name',                                              'No module code'),
('OSC','course',    'courses',                     'course_name',                                              'No course code'),
('OSC','department','departments',                 'department_name',                                          'Direct'),
('OSC','term',      'registration_period',         'semester (via enrollments.period_id)',                     '"Autumn 2026" -> 2026-27 S1');


-- =====================================================================
-- 4. CLASH RESOLUTION TABLES
-- =====================================================================

-- 4a. Terms: 7 different formats -> one standard (term_code)
-- Business question: which academic term does each source label mean?
-- Watch out: ROB "2025-S2" is SPRING 2026, but CAR "2025-2" is AUTUMN 2025.
-- The labels look alike but mean different terms (semantic conflict),
-- so every label was checked against the registration dates.
CREATE TABLE integration.term_map (
    university_code CHAR(3)     NOT NULL REFERENCES integration.university,
    source_term     VARCHAR(40) NOT NULL,
    academic_year   CHAR(7)     NOT NULL,
    semester        CHAR(2)     NOT NULL CHECK (semester IN ('S1','S2','SU')),
    term_code       VARCHAR(15) GENERATED ALWAYS AS (academic_year || ' ' || semester) STORED,
    PRIMARY KEY (university_code, source_term)
);

INSERT INTO integration.term_map (university_code, source_term, academic_year, semester) VALUES
('GUI', '2025-26 Semester 1', '2025-26', 'S1'),
('GUI', '2025-26 Semester 2', '2025-26', 'S2'),
('GUI', '2026-27 Semester 1', '2026-27', 'S1'),
('ROB', '2025-S1',            '2025-26', 'S1'),
('ROB', '2025-S2',            '2025-26', 'S2'),
('ROB', '2026-S1',            '2026-27', 'S1'),
('CAR', '2025-2',             '2025-26', 'S1'),
('CAR', '2026-1',             '2025-26', 'S2'),
('CAR', '2026-2',             '2026-27', 'S1'),
('STE', 'AUT26',              '2026-27', 'S1'),
('STE', 'SPR27',              '2026-27', 'S2'),
('STE', 'SUM27',              '2026-27', 'SU'),
('STE', 'AUT27',              '2027-28', 'S1'),
('STE', 'SPR28',              '2027-28', 'S2'),
('STE', 'SUM28',              '2027-28', 'SU'),
('MIL', 'Semester 1 2026',    '2026-27', 'S1'),
('MIL', 'Semester 2 2026',    '2026-27', 'S2'),
('ROG', '2026-1',             '2025-26', 'S2'),
('ROG', '2026-2',             '2026-27', 'S1'),
('OSC', 'Autumn 2026',        '2026-27', 'S1'),
('OSC', 'Spring 2027',        '2026-27', 'S2'),
('OSC', 'Summer 2027',        '2026-27', 'SU');

-- 4b. Registration status: 3 vocabularies -> Enrolled | Completed | Withdrawn
-- (members with no status column get it derived from the grade in v_enrolment)
CREATE TABLE integration.status_map (
    university_code  CHAR(3)     NOT NULL REFERENCES integration.university,
    source_status    VARCHAR(20) NOT NULL,
    enrolment_status VARCHAR(10) NOT NULL CHECK (enrolment_status IN ('Enrolled','Completed','Withdrawn')),
    PRIMARY KEY (university_code, source_status)
);

INSERT INTO integration.status_map VALUES
('GUI', 'Registered', 'Enrolled'),
('GUI', 'Completed',  'Completed'),
('GUI', 'Dropped',    'Withdrawn'),
('STE', 'Registered', 'Enrolled'),
('STE', 'Active',     'Enrolled'),
('STE', 'Completed',  'Completed'),
('MIL', 'active',     'Enrolled'),
('MIL', 'completed',  'Completed'),
('MIL', 'cancelled',  'Withdrawn');

-- 4c. Test records found in the sources (excluded from the warehouse)
CREATE TABLE integration.excluded_students (
    university_code   CHAR(3)      NOT NULL REFERENCES integration.university,
    source_student_id INTEGER      NOT NULL,
    reason            VARCHAR(150) NOT NULL,
    PRIMARY KEY (university_code, source_student_id)
);

INSERT INTO integration.excluded_students VALUES
('CAR', 999, 'Test record (maria.test999@example.com)'),
('OSC', 11,  'Test record from Assessment 1 trigger test ("Test Student")'),
('OSC', 12,  'Test record from Assessment 1 trigger test ("Test Student", duplicate email)');


-- =====================================================================
-- 5. STANDARDISED VIEWS (7 source models -> 1 common model)
-- =====================================================================

-- 5a. Students (personal data stays here; Part 3 pseudonymises it)
CREATE VIEW integration.v_student AS
SELECT 'GUI'::CHAR(3) AS university_code, student_id AS source_student_id,
       TRIM(first_name) AS first_name, TRIM(last_name) AS last_name,
       LOWER(email) AS email, enrollment_date AS enrolment_date
FROM stg_guilherme.students
UNION ALL
SELECT 'ROB', student_id, TRIM(first_name), TRIM(last_name), LOWER(email), enrollment_date
FROM stg_roberto.student
UNION ALL
SELECT 'CAR', student_id, TRIM(first_name), TRIM(last_name), LOWER(email_address), enrollment_date
FROM stg_carolina.student
UNION ALL
SELECT 'STE', student_id, TRIM(first_name), TRIM(last_name), LOWER(email), enrollment_date
FROM stg_stephanie.students
UNION ALL
SELECT 'MIL', student_id, TRIM(student_firstname), TRIM(student_lastname), LOWER(email), enrolled_date::DATE
FROM stg_mile.students
UNION ALL
SELECT 'ROG', student_id, TRIM(first_name), TRIM(last_name), LOWER(email), enrollment_date
FROM stg_rogelio.students
UNION ALL
SELECT 'OSC', student_id, TRIM(first_name), TRIM(last_name), LOWER(email), NULL::DATE
FROM stg_oscar.students;

COMMENT ON VIEW integration.v_student IS
    'All students of the 7 members in the shared format (contains personal data)';


-- 5b. Enrolments with grade, module, course, department and source term
--     (one row = one student in one class group = the grain of the fact table)
CREATE VIEW integration.v_enrolment_source AS
-- Guilherme: grade in a separate table, term in registration_periods
SELECT 'GUI'::CHAR(3) AS university_code, r.registration_id::TEXT AS source_enrolment_id,
       r.student_id AS source_student_id, m.module_id AS source_module_id,
       m.module_code::TEXT AS module_code, m.title::TEXT AS module_title, NULL::INTEGER AS module_credits,
       c.course_code::TEXT AS course_code, c.title::TEXT AS course_title,
       d.department_name::TEXT AS department_name,
       rp.semester::TEXT AS source_term, r.registration_date, r.status::TEXT AS source_status,
       gr.grade_value::NUMERIC(5,2) AS grade_value
FROM stg_guilherme.registrations r
JOIN stg_guilherme.class_groups g          ON g.group_id = r.group_id
JOIN stg_guilherme.modules m               ON m.module_id = g.module_id
JOIN stg_guilherme.courses c               ON c.course_id = m.course_id
JOIN stg_guilherme.departments d           ON d.department_id = c.department_id
JOIN stg_guilherme.registration_periods rp ON rp.period_id = g.period_id
LEFT JOIN stg_guilherme.grades gr          ON gr.registration_id = r.registration_id
UNION ALL
-- Roberto: singular tables, no codes, no status, term as text on the group
SELECT 'ROB', r.registration_id::TEXT, r.student_id, m.module_id,
       NULL, m.module_name, NULL, NULL, c.title, d.dept_name,
       cg.semester, r.registration_date, NULL, r.grade
FROM stg_roberto.registration r
JOIN stg_roberto.class_group cg ON cg.group_id = r.group_id
JOIN stg_roberto.module m       ON m.module_id = cg.module_id
JOIN stg_roberto.course c       ON c.course_id = m.course_id
JOIN stg_roberto.department d   ON d.department_id = c.department_id
UNION ALL
-- Carolina: "subject" = course, "teacher" = professor, "group_class" = class group
SELECT 'CAR', r.registration_id::TEXT, r.student_id, m.modules_id,
       NULL, m.title, NULL, NULL, s.subject_title, d.department_name,
       g.semester, r.start_date, NULL, r.grade
FROM stg_carolina.registration r
JOIN stg_carolina.group_class g  ON g.group_id = r.group_id
JOIN stg_carolina.modules m      ON m.modules_id = g.modules_id
JOIN stg_carolina.subject s      ON s.subject_id = m.subject_id
JOIN stg_carolina.department d   ON d.department_id = s.department_id
UNION ALL
-- Stephanie: grade in a separate table (INTEGER), term codes AUT/SPR/SUM
SELECT 'STE', r.registration_id::TEXT, r.student_id, m.module_id,
       m.module_code, m.module_name, NULL, c.course_code, c.title, d.department_name,
       g.semester, r.registration_date, r.status, gr.grade_value::NUMERIC(5,2)
FROM stg_stephanie.student_group_registrations r
JOIN stg_stephanie.class_groups g  ON g.group_id = r.group_id
JOIN stg_stephanie.modules m       ON m.module_id = g.module_id
JOIN stg_stephanie.courses c       ON c.course_id = m.course_id
JOIN stg_stephanie.departments d   ON d.department_id = c.department_id
LEFT JOIN stg_stephanie.grades gr  ON gr.registration_id = r.registration_id
UNION ALL
-- Mile: term on the MODULE (module -> period -> course), module-level credits
SELECT 'MIL', r.registration_id::TEXT, r.student_id, m.module_id,
       m.module_code, m.module_name, m.credits, c.course_code, c.course_name, d.department_name,
       p.period_name || ' ' || p.academic_year, r.registration_date, r.status, r.grade
FROM stg_mile.student_group_registrations r
JOIN stg_mile.class_groups g  ON g.class_group_id = r.class_group_id
JOIN stg_mile.modules m       ON m.module_id = g.module_id
JOIN stg_mile.periods p       ON p.period_id = m.period_id
JOIN stg_mile.courses c       ON c.course_id = p.course_id
JOIN stg_mile.departments d   ON d.department_id = c.department_id
UNION ALL
-- Rogelio: no status, term as text on the group
SELECT 'ROG', r.registration_id::TEXT, r.student_id, m.module_id,
       m.module_code, m.title, m.credits, c.course_code, c.title, d.department_name,
       g.semester, r.registration_date, NULL, r.grade
FROM stg_rogelio.registrations r
JOIN stg_rogelio.class_groups g ON g.group_id = r.group_id
JOIN stg_rogelio.modules m      ON m.module_id = g.module_id
JOIN stg_rogelio.courses c      ON c.course_id = m.course_id
JOIN stg_rogelio.departments d  ON d.department_id = c.department_id
UNION ALL
-- Oscar: no registration id (composite key), term on the ENROLMENT
SELECT 'OSC', e.student_id || '-' || e.group_id, e.student_id, m.module_id,
       NULL, m.module_name, NULL, NULL, c.course_name, d.department_name,
       rp.semester, e.enrollment_date, NULL, e.grade
FROM stg_oscar.enrollments e
JOIN stg_oscar.groups g               ON g.group_id = e.group_id
JOIN stg_oscar.modules m              ON m.module_id = g.module_id
JOIN stg_oscar.courses c              ON c.course_id = m.course_id
JOIN stg_oscar.departments d          ON d.department_id = c.department_id
JOIN stg_oscar.registration_period rp ON rp.period_id = e.period_id;

COMMENT ON VIEW integration.v_enrolment_source IS
    'Enrolments of the 7 members with columns renamed to the shared model (values not yet standardised)';


-- 5c. Enrolments with every clash resolved + data quality flag
-- Business question: which enrolments are valid for the warehouse,
-- and why is any row rejected?
CREATE VIEW integration.v_enrolment AS
SELECT s.university_code,
       s.source_enrolment_id,
       s.source_student_id,
       s.source_module_id,
       s.module_code,
       TRIM(s.module_title)   AS module_title,
       s.module_credits,
       s.course_code,
       TRIM(s.course_title)   AS course_title,
       TRIM(s.department_name) AS department_name,
       s.source_term,
       tm.term_code,
       tm.academic_year,
       tm.semester,
       s.registration_date,
       COALESCE(sm.enrolment_status,
                CASE WHEN s.grade_value IS NOT NULL THEN 'Completed' ELSE 'Enrolled' END)
                              AS enrolment_status,
       s.grade_value,
       CASE
           WHEN ex.source_student_id IS NOT NULL         THEN 'Excluded: test record'
           WHEN s.grade_value NOT BETWEEN 0 AND 100      THEN 'Rejected: grade outside 0-100'
           WHEN tm.term_code IS NULL                     THEN 'Rejected: term not mapped'
           ELSE NULL
       END AS dq_issue
FROM integration.v_enrolment_source s
LEFT JOIN integration.term_map tm
       ON tm.university_code = s.university_code AND tm.source_term = s.source_term
LEFT JOIN integration.status_map sm
       ON sm.university_code = s.university_code AND sm.source_status = s.source_status
LEFT JOIN integration.excluded_students ex
       ON ex.university_code = s.university_code AND ex.source_student_id = s.source_student_id;

COMMENT ON VIEW integration.v_enrolment IS
    'Enrolments in the shared format with standard term and status; dq_issue IS NULL = ready for the warehouse';

COMMIT;
