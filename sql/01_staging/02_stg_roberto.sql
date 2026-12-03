-- =====================================================================
-- University Campus Alliance - STAGING: roberto
-- Owner: Roberto
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_roberto in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : department, course, prerequisite, module, professor, student, class_group, registration
-- Tables excluded : -
-- Rows loaded     : 86
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_roberto CASCADE;
CREATE SCHEMA stg_roberto;
COMMENT ON SCHEMA stg_roberto IS 'Staging (raw copy) of roberto''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_roberto.department (
    department_id integer NOT NULL,
    dept_name character varying(100) NOT NULL,
    building character varying(100) NOT NULL
);

CREATE TABLE stg_roberto.course (
    course_id integer NOT NULL,
    department_id integer NOT NULL,
    title character varying(100) NOT NULL,
    credits integer NOT NULL
);

CREATE TABLE stg_roberto.prerequisite (
    course_id integer NOT NULL,
    prerequisite_course_id integer NOT NULL,
    CONSTRAINT prerequisite_check CHECK ((course_id <> prerequisite_course_id))
);

CREATE TABLE stg_roberto.module (
    module_id integer NOT NULL,
    course_id integer NOT NULL,
    module_name character varying(100) NOT NULL,
    hours integer NOT NULL
);

CREATE TABLE stg_roberto.professor (
    professor_id integer NOT NULL,
    department_id integer NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    email character varying(100) NOT NULL
);

CREATE TABLE stg_roberto.student (
    student_id integer NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    email character varying(100) NOT NULL,
    enrollment_date date NOT NULL
);

CREATE TABLE stg_roberto.class_group (
    group_id integer NOT NULL,
    module_id integer NOT NULL,
    professor_id integer NOT NULL,
    semester character varying(20) NOT NULL,
    schedule character varying(100) NOT NULL,
    location character varying(100) NOT NULL
);

CREATE TABLE stg_roberto.registration (
    registration_id integer NOT NULL,
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    registration_date date DEFAULT CURRENT_DATE NOT NULL,
    grade numeric(5,2)
);

-- 2. Data -------------------------------------------------------------

-- department: 4 rows
INSERT INTO stg_roberto.department VALUES (1, 'Computing', 'Block A');
INSERT INTO stg_roberto.department VALUES (2, 'Business', 'Block B');
INSERT INTO stg_roberto.department VALUES (3, 'Design', 'Block C');
INSERT INTO stg_roberto.department VALUES (4, 'Science', 'Block D');

-- course: 7 rows
INSERT INTO stg_roberto.course VALUES (1, 1, 'Programming Fundamentals', 5);
INSERT INTO stg_roberto.course VALUES (2, 1, 'Database Design', 5);
INSERT INTO stg_roberto.course VALUES (3, 1, 'Advanced Databases', 5);
INSERT INTO stg_roberto.course VALUES (4, 2, 'Business Basics', 5);
INSERT INTO stg_roberto.course VALUES (5, 2, 'Marketing Principles', 5);
INSERT INTO stg_roberto.course VALUES (6, 3, 'Graphic Design', 5);
INSERT INTO stg_roberto.course VALUES (7, 4, 'Statistics', 5);

-- prerequisite: 4 rows
INSERT INTO stg_roberto.prerequisite VALUES (2, 1);
INSERT INTO stg_roberto.prerequisite VALUES (3, 2);
INSERT INTO stg_roberto.prerequisite VALUES (3, 1);
INSERT INTO stg_roberto.prerequisite VALUES (5, 4);

-- module: 9 rows
INSERT INTO stg_roberto.module VALUES (1, 1, 'Python Basics', 40);
INSERT INTO stg_roberto.module VALUES (2, 1, 'Functions and Data', 35);
INSERT INTO stg_roberto.module VALUES (3, 2, 'Relational Model', 30);
INSERT INTO stg_roberto.module VALUES (4, 2, 'SQL Queries', 40);
INSERT INTO stg_roberto.module VALUES (5, 3, 'Query Optimization', 35);
INSERT INTO stg_roberto.module VALUES (6, 4, 'Introduction to Business', 30);
INSERT INTO stg_roberto.module VALUES (7, 5, 'Digital Marketing', 35);
INSERT INTO stg_roberto.module VALUES (8, 6, 'Layout and Typography', 40);
INSERT INTO stg_roberto.module VALUES (9, 7, 'Descriptive Statistics', 35);

-- professor: 6 rows
INSERT INTO stg_roberto.professor VALUES (1, 1, 'Aoife', 'Murphy', 'aoife.murphy@college.example');
INSERT INTO stg_roberto.professor VALUES (2, 1, 'Liam', 'Byrne', 'liam.byrne@college.example');
INSERT INTO stg_roberto.professor VALUES (3, 2, 'Sinead', 'Kelly', 'sinead.kelly@college.example');
INSERT INTO stg_roberto.professor VALUES (4, 2, 'Conor', 'Walsh', 'conor.walsh@college.example');
INSERT INTO stg_roberto.professor VALUES (5, 3, 'Niamh', 'Doyle', 'niamh.doyle@college.example');
INSERT INTO stg_roberto.professor VALUES (6, 4, 'Declan', 'Ryan', 'declan.ryan@college.example');

-- student: 12 rows
INSERT INTO stg_roberto.student VALUES (1, 'Emma', 'Brennan', 'emma.brennan@student.college.example', '2025-08-25');
INSERT INTO stg_roberto.student VALUES (2, 'Jack', 'Doherty', 'jack.doherty@student.college.example', '2025-08-25');
INSERT INTO stg_roberto.student VALUES (3, 'Sophie', 'Nolan', 'sophie.nolan@student.college.example', '2025-08-26');
INSERT INTO stg_roberto.student VALUES (4, 'Adam', 'Fitzgerald', 'adam.fitzgerald@student.college.example', '2025-08-26');
INSERT INTO stg_roberto.student VALUES (5, 'Chloe', 'McCarthy', 'chloe.mccarthy@student.college.example', '2025-08-27');
INSERT INTO stg_roberto.student VALUES (6, 'Daniel', 'Gallagher', 'daniel.gallagher@student.college.example', '2025-08-27');
INSERT INTO stg_roberto.student VALUES (7, 'Grace', 'Kavanagh', 'grace.kavanagh@student.college.example', '2025-08-28');
INSERT INTO stg_roberto.student VALUES (8, 'Noah', 'Lynch', 'noah.lynch@student.college.example', '2025-08-28');
INSERT INTO stg_roberto.student VALUES (9, 'Isabel', 'Costa', 'isabel.costa@student.college.example', '2026-08-24');
INSERT INTO stg_roberto.student VALUES (10, 'Mateo', 'Silva', 'mateo.silva@student.college.example', '2026-08-24');
INSERT INTO stg_roberto.student VALUES (11, 'Lucia', 'Fernandez', 'lucia.fernandez@student.college.example', '2026-08-25');
INSERT INTO stg_roberto.student VALUES (12, 'Tomas', 'Novak', 'tomas.novak@student.college.example', '2026-08-25');

-- class_group: 11 rows
INSERT INTO stg_roberto.class_group VALUES (1, 1, 1, '2025-S1', 'Mon 09:00-11:00', 'Room A101');
INSERT INTO stg_roberto.class_group VALUES (2, 2, 1, '2025-S2', 'Tue 10:00-12:00', 'Room A102');
INSERT INTO stg_roberto.class_group VALUES (3, 3, 2, '2025-S2', 'Wed 09:00-11:00', 'Room A103');
INSERT INTO stg_roberto.class_group VALUES (4, 4, 2, '2025-S2', 'Thu 14:00-16:00', 'Lab A201');
INSERT INTO stg_roberto.class_group VALUES (5, 5, 2, '2026-S1', 'Fri 09:00-11:00', 'Lab A202');
INSERT INTO stg_roberto.class_group VALUES (6, 6, 3, '2025-S1', 'Mon 13:00-15:00', 'Room B101');
INSERT INTO stg_roberto.class_group VALUES (7, 7, 4, '2025-S2', 'Tue 14:00-16:00', 'Room B102');
INSERT INTO stg_roberto.class_group VALUES (8, 8, 5, '2025-S1', 'Wed 10:00-12:00', 'Studio C101');
INSERT INTO stg_roberto.class_group VALUES (9, 9, 6, '2025-S1', 'Thu 09:00-11:00', 'Room D101');
INSERT INTO stg_roberto.class_group VALUES (10, 1, 2, '2026-S1', 'Mon 09:00-11:00', 'Room A101');
INSERT INTO stg_roberto.class_group VALUES (11, 6, 4, '2026-S1', 'Tue 09:00-11:00', 'Room B101');

-- registration: 33 rows
INSERT INTO stg_roberto.registration VALUES (2, 1, 2, '2026-01-19', 82.00);
INSERT INTO stg_roberto.registration VALUES (3, 1, 3, '2026-01-19', 74.00);
INSERT INTO stg_roberto.registration VALUES (4, 1, 4, '2026-01-20', 88.50);
INSERT INTO stg_roberto.registration VALUES (5, 1, 5, '2026-08-31', NULL);
INSERT INTO stg_roberto.registration VALUES (7, 2, 2, '2026-01-19', 70.50);
INSERT INTO stg_roberto.registration VALUES (8, 2, 3, '2026-01-20', 58.00);
INSERT INTO stg_roberto.registration VALUES (9, 2, 4, '2026-01-20', 61.00);
INSERT INTO stg_roberto.registration VALUES (10, 3, 1, '2025-09-02', 91.00);
INSERT INTO stg_roberto.registration VALUES (11, 3, 2, '2026-01-19', 87.50);
INSERT INTO stg_roberto.registration VALUES (12, 3, 3, '2026-01-19', 93.00);
INSERT INTO stg_roberto.registration VALUES (13, 3, 4, '2026-01-20', 90.00);
INSERT INTO stg_roberto.registration VALUES (14, 3, 5, '2026-08-31', NULL);
INSERT INTO stg_roberto.registration VALUES (15, 4, 6, '2025-09-02', 72.00);
INSERT INTO stg_roberto.registration VALUES (16, 4, 7, '2026-01-21', 68.50);
INSERT INTO stg_roberto.registration VALUES (17, 5, 6, '2025-09-03', 80.00);
INSERT INTO stg_roberto.registration VALUES (18, 5, 7, '2026-01-21', 85.50);
INSERT INTO stg_roberto.registration VALUES (19, 5, 8, '2025-09-03', 76.00);
INSERT INTO stg_roberto.registration VALUES (20, 6, 8, '2025-09-03', 69.00);
INSERT INTO stg_roberto.registration VALUES (21, 6, 9, '2025-09-04', 73.50);
INSERT INTO stg_roberto.registration VALUES (22, 7, 9, '2025-09-04', 81.00);
INSERT INTO stg_roberto.registration VALUES (23, 7, 1, '2025-09-04', 75.50);
INSERT INTO stg_roberto.registration VALUES (24, 8, 6, '2025-09-05', 55.00);
INSERT INTO stg_roberto.registration VALUES (25, 8, 9, '2025-09-05', 62.50);
INSERT INTO stg_roberto.registration VALUES (26, 9, 10, '2026-09-01', NULL);
INSERT INTO stg_roberto.registration VALUES (27, 9, 11, '2026-09-01', NULL);
INSERT INTO stg_roberto.registration VALUES (28, 10, 10, '2026-09-01', NULL);
INSERT INTO stg_roberto.registration VALUES (29, 10, 11, '2026-09-02', NULL);
INSERT INTO stg_roberto.registration VALUES (30, 11, 10, '2026-09-02', NULL);
INSERT INTO stg_roberto.registration VALUES (31, 11, 11, '2026-09-03', NULL);
INSERT INTO stg_roberto.registration VALUES (32, 12, 10, '2026-09-03', NULL);
INSERT INTO stg_roberto.registration VALUES (33, 12, 11, '2026-09-04', NULL);
INSERT INTO stg_roberto.registration VALUES (1, 1, 1, '2025-09-01', 80.00);
INSERT INTO stg_roberto.registration VALUES (6, 2, 1, '2025-09-01', 75.00);

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_roberto.class_group
    ADD CONSTRAINT class_group_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_roberto.course
    ADD CONSTRAINT course_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_roberto.department
    ADD CONSTRAINT department_dept_name_key UNIQUE (dept_name);

ALTER TABLE ONLY stg_roberto.department
    ADD CONSTRAINT department_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_roberto.module
    ADD CONSTRAINT module_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_roberto.prerequisite
    ADD CONSTRAINT prerequisite_pkey PRIMARY KEY (course_id, prerequisite_course_id);

ALTER TABLE ONLY stg_roberto.professor
    ADD CONSTRAINT professor_email_key UNIQUE (email);

ALTER TABLE ONLY stg_roberto.professor
    ADD CONSTRAINT professor_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_roberto.registration
    ADD CONSTRAINT registration_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_roberto.student
    ADD CONSTRAINT student_email_key UNIQUE (email);

ALTER TABLE ONLY stg_roberto.student
    ADD CONSTRAINT student_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_roberto.registration
    ADD CONSTRAINT uq_registration_student_group UNIQUE (student_id, group_id);

COMMIT;
