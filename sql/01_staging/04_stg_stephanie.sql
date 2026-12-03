-- =====================================================================
-- University Campus Alliance - STAGING: stephanie
-- Owner: Stephanie
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_stephanie in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : departments, courses, course_prerequisites, modules, professors, students, class_groups, student_group_registrations, grades
-- Tables excluded : -
-- Rows loaded     : 46
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_stephanie CASCADE;
CREATE SCHEMA stg_stephanie;
COMMENT ON SCHEMA stg_stephanie IS 'Staging (raw copy) of stephanie''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_stephanie.departments (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    department_code character varying(10) NOT NULL,
    building character varying(100)
);

CREATE TABLE stg_stephanie.courses (
    course_id integer NOT NULL,
    course_code character varying(20) NOT NULL,
    title character varying(150) NOT NULL,
    credits integer NOT NULL,
    department_id integer NOT NULL,
    CONSTRAINT courses_credits_check CHECK (((credits >= 1) AND (credits <= 60)))
);

CREATE TABLE stg_stephanie.course_prerequisites (
    course_id integer NOT NULL,
    prerequisite_course_id integer NOT NULL,
    CONSTRAINT chk_no_self_prerequisite CHECK ((course_id <> prerequisite_course_id))
);

CREATE TABLE stg_stephanie.modules (
    module_id integer NOT NULL,
    module_code character varying(30) NOT NULL,
    module_name character varying(150) NOT NULL,
    course_id integer NOT NULL
);

CREATE TABLE stg_stephanie.professors (
    professor_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_stephanie.students (
    student_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL,
    enrollment_date date DEFAULT CURRENT_DATE NOT NULL
);

CREATE TABLE stg_stephanie.class_groups (
    group_id integer NOT NULL,
    group_name character varying(50) NOT NULL,
    schedule_time character varying(100) NOT NULL,
    location character varying(100) NOT NULL,
    semester character varying(20) NOT NULL,
    module_id integer NOT NULL,
    professor_id integer NOT NULL
);

CREATE TABLE stg_stephanie.student_group_registrations (
    registration_id integer NOT NULL,
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    registration_date date DEFAULT CURRENT_DATE NOT NULL,
    status character varying(20) DEFAULT 'Registered'::character varying NOT NULL
);

CREATE TABLE stg_stephanie.grades (
    grade_id integer NOT NULL,
    registration_id integer NOT NULL,
    grade_value integer,
    grade_date date,
    comments character varying(255),
    CONSTRAINT chk_grade_completeness CHECK ((((grade_value IS NULL) AND (grade_date IS NULL)) OR ((grade_value IS NOT NULL) AND (grade_date IS NOT NULL)))),
    CONSTRAINT grades_grade_value_check CHECK (((grade_value >= 0) AND (grade_value <= 100)))
);

-- 2. Data -------------------------------------------------------------

-- departments: 3 rows
INSERT INTO stg_stephanie.departments VALUES (1, 'School of Computing and Data', 'COMP', 'Liffey Building');
INSERT INTO stg_stephanie.departments VALUES (2, 'School of Business and Finance', 'BUSN', 'Grand Canal Hall');
INSERT INTO stg_stephanie.departments VALUES (3, 'School of Arts and Humanities', 'ARTS', 'Merrion House');

-- courses: 5 rows
INSERT INTO stg_stephanie.courses VALUES (1, 'HDIP-DA', 'Higher Diploma in Data Analytics', 60, 1);
INSERT INTO stg_stephanie.courses VALUES (2, 'BSC-CS', 'BSc in Computer Science', 60, 1);
INSERT INTO stg_stephanie.courses VALUES (3, 'MSC-FIN', 'MSc in Financial Technology', 60, 2);
INSERT INTO stg_stephanie.courses VALUES (4, 'BA-ECON', 'BA in Economics and Policy', 60, 2);
INSERT INTO stg_stephanie.courses VALUES (5, 'BA-DIG', 'BA in Digital Media', 60, 3);

-- course_prerequisites: 3 rows
INSERT INTO stg_stephanie.course_prerequisites VALUES (1, 2);
INSERT INTO stg_stephanie.course_prerequisites VALUES (3, 4);
INSERT INTO stg_stephanie.course_prerequisites VALUES (2, 5);

-- modules: 6 rows
INSERT INTO stg_stephanie.modules VALUES (1, 'ANL106', 'Data Management and Databases', 1);
INSERT INTO stg_stephanie.modules VALUES (2, 'ANL107', 'Statistical Programming in R', 1);
INSERT INTO stg_stephanie.modules VALUES (3, 'CS201', 'Algorithms and Data Structures', 2);
INSERT INTO stg_stephanie.modules VALUES (4, 'FIN301', 'Quantitative Risk Analysis', 3);
INSERT INTO stg_stephanie.modules VALUES (5, 'ECON101', 'Microeconomics Principles', 4);
INSERT INTO stg_stephanie.modules VALUES (6, 'DIG105', 'Visual Storytelling and UX', 5);

-- professors: 5 rows
INSERT INTO stg_stephanie.professors VALUES (1, 'Aoife', 'Murphy', 'aoife.murphy@dublinuni.example', 1);
INSERT INTO stg_stephanie.professors VALUES (2, 'Liam', 'OConnor', 'liam.oconnor@dublinuni.example', 1);
INSERT INTO stg_stephanie.professors VALUES (3, 'Ciara', 'Byrne', 'ciara.byrne@dublinuni.example', 2);
INSERT INTO stg_stephanie.professors VALUES (4, 'Declan', 'Walsh', 'declan.walsh@dublinuni.example', 2);
INSERT INTO stg_stephanie.professors VALUES (5, 'Niamh', 'Kelly', 'niamh.kelly@dublinuni.example', 3);

-- students: 6 rows
INSERT INTO stg_stephanie.students VALUES (1, 'Mariana', 'Silva', 'mariana.silva@student.dublinuni.example', '2026-09-14');
INSERT INTO stg_stephanie.students VALUES (2, 'Sean', 'Doyle', 'sean.doyle@student.dublinuni.example', '2026-09-14');
INSERT INTO stg_stephanie.students VALUES (3, 'Bruna', 'Costa', 'bruna.costa@student.dublinuni.example', '2026-09-14');
INSERT INTO stg_stephanie.students VALUES (4, 'Conor', 'Ryan', 'conor.ryan@student.dublinuni.example', '2026-09-15');
INSERT INTO stg_stephanie.students VALUES (5, 'Lucas', 'Oliveira', 'lucas.oliveira@student.dublinuni.example', '2026-09-15');
INSERT INTO stg_stephanie.students VALUES (6, 'Maeve', 'Gallagher', 'maeve.gallagher@student.dublinuni.example', '2026-09-16');

-- class_groups: 6 rows
INSERT INTO stg_stephanie.class_groups VALUES (1, 'DA-GRP-A', 'Mon 18:00-21:00', 'Room L101', 'AUT26', 1, 1);
INSERT INTO stg_stephanie.class_groups VALUES (2, 'DA-GRP-B', 'Wed 18:00-21:00', 'Room L102', 'SPR27', 2, 2);
INSERT INTO stg_stephanie.class_groups VALUES (3, 'CS-GRP-A', 'Tue 10:00-13:00', 'Lab L204', 'SUM27', 3, 2);
INSERT INTO stg_stephanie.class_groups VALUES (4, 'FIN-GRP-A', 'Thu 14:00-17:00', 'Room G301', 'AUT27', 4, 3);
INSERT INTO stg_stephanie.class_groups VALUES (5, 'ECON-GRP-A', 'Fri 09:00-12:00', 'Room G105', 'SPR28', 5, 4);
INSERT INTO stg_stephanie.class_groups VALUES (6, 'DIG-GRP-A', 'Mon 14:00-17:00', 'Studio M12', 'SUM28', 6, 5);

-- student_group_registrations: 6 rows
INSERT INTO stg_stephanie.student_group_registrations VALUES (1, 1, 1, '2026-09-18', 'Active');
INSERT INTO stg_stephanie.student_group_registrations VALUES (2, 2, 2, '2026-09-18', 'Active');
INSERT INTO stg_stephanie.student_group_registrations VALUES (3, 3, 3, '2026-09-19', 'Active');
INSERT INTO stg_stephanie.student_group_registrations VALUES (4, 4, 4, '2026-09-19', 'Active');
INSERT INTO stg_stephanie.student_group_registrations VALUES (5, 5, 5, '2026-09-20', 'Completed');
INSERT INTO stg_stephanie.student_group_registrations VALUES (6, 6, 6, '2026-09-20', 'Active');

-- grades: 6 rows
INSERT INTO stg_stephanie.grades VALUES (1, 1, 85, '2026-11-10', 'Strong relational design and SQL queries');
INSERT INTO stg_stephanie.grades VALUES (2, 2, 72, '2026-11-10', 'Good statistical modeling, minor formatting issues');
INSERT INTO stg_stephanie.grades VALUES (3, 3, 64, '2026-11-11', 'Solid understanding of data structures');
INSERT INTO stg_stephanie.grades VALUES (4, 4, 91, '2026-11-11', 'Excellent quantitative analysis');
INSERT INTO stg_stephanie.grades VALUES (5, 5, 55, '2026-11-12', 'Passed, needs improvement in elasticity concepts');
INSERT INTO stg_stephanie.grades VALUES (6, 6, 78, '2026-11-12', 'Creative prototype and clear user flow');

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_stephanie.class_groups
    ADD CONSTRAINT class_groups_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_stephanie.course_prerequisites
    ADD CONSTRAINT course_prerequisites_pkey PRIMARY KEY (course_id, prerequisite_course_id);

ALTER TABLE ONLY stg_stephanie.courses
    ADD CONSTRAINT courses_course_code_key UNIQUE (course_code);

ALTER TABLE ONLY stg_stephanie.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_stephanie.departments
    ADD CONSTRAINT departments_department_code_key UNIQUE (department_code);

ALTER TABLE ONLY stg_stephanie.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_stephanie.grades
    ADD CONSTRAINT grades_pkey PRIMARY KEY (grade_id);

ALTER TABLE ONLY stg_stephanie.grades
    ADD CONSTRAINT grades_registration_id_key UNIQUE (registration_id);

ALTER TABLE ONLY stg_stephanie.modules
    ADD CONSTRAINT modules_module_code_key UNIQUE (module_code);

ALTER TABLE ONLY stg_stephanie.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_stephanie.professors
    ADD CONSTRAINT professors_email_key UNIQUE (email);

ALTER TABLE ONLY stg_stephanie.professors
    ADD CONSTRAINT professors_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_stephanie.student_group_registrations
    ADD CONSTRAINT student_group_registrations_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_stephanie.students
    ADD CONSTRAINT students_email_key UNIQUE (email);

ALTER TABLE ONLY stg_stephanie.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_stephanie.class_groups
    ADD CONSTRAINT uq_group_semester UNIQUE (group_name, semester);

ALTER TABLE ONLY stg_stephanie.student_group_registrations
    ADD CONSTRAINT uq_student_group UNIQUE (student_id, group_id);

COMMIT;
