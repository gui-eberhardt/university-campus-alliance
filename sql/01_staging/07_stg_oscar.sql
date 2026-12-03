-- =====================================================================
-- University Campus Alliance - STAGING: oscar
-- Owner: Oscar
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_oscar in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : departments, courses, prerequisites, modules, professors, students, registration_period, groups, enrollments
-- Tables excluded : student_audit (OLTP audit log); members, trainers, classes, bookings, membership_plans (gym exercise, not university data)
-- Rows loaded     : 57
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_oscar CASCADE;
CREATE SCHEMA stg_oscar;
COMMENT ON SCHEMA stg_oscar IS 'Staging (raw copy) of oscar''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_oscar.departments (
    department_id integer NOT NULL,
    department_name character varying(80) NOT NULL,
    office character varying(80)
);

CREATE TABLE stg_oscar.courses (
    course_id integer NOT NULL,
    course_name character varying(100) NOT NULL,
    credits integer NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_oscar.prerequisites (
    course_id integer NOT NULL,
    prerequisite_course_id integer NOT NULL
);

CREATE TABLE stg_oscar.modules (
    module_id integer NOT NULL,
    module_name character varying(100) NOT NULL,
    course_id integer NOT NULL
);

CREATE TABLE stg_oscar.professors (
    professor_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_oscar.students (
    student_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL
);

CREATE TABLE stg_oscar.registration_period (
    period_id integer NOT NULL,
    semester character varying(30) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL
);

CREATE TABLE stg_oscar.groups (
    group_id integer NOT NULL,
    group_name character varying(50) NOT NULL,
    schedule character varying(80),
    location character varying(80),
    professor_id integer NOT NULL,
    module_id integer NOT NULL
);

CREATE TABLE stg_oscar.enrollments (
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    period_id integer NOT NULL,
    enrollment_date date NOT NULL,
    grade numeric(5,2)
);

-- 2. Data -------------------------------------------------------------

-- departments: 3 rows
INSERT INTO stg_oscar.departments VALUES (1, 'Computing', 'A101');
INSERT INTO stg_oscar.departments VALUES (2, 'Business', 'B205');
INSERT INTO stg_oscar.departments VALUES (3, 'Engineering', 'C310');

-- courses: 3 rows
INSERT INTO stg_oscar.courses VALUES (1, 'Software Development', 20, 1);
INSERT INTO stg_oscar.courses VALUES (2, 'Business Management', 20, 2);
INSERT INTO stg_oscar.courses VALUES (3, 'Mechanical Engineering', 20, 3);

-- prerequisites: 3 rows
INSERT INTO stg_oscar.prerequisites VALUES (2, 1);
INSERT INTO stg_oscar.prerequisites VALUES (3, 1);
INSERT INTO stg_oscar.prerequisites VALUES (3, 2);

-- modules: 3 rows
INSERT INTO stg_oscar.modules VALUES (1, 'Database Systems', 1);
INSERT INTO stg_oscar.modules VALUES (2, 'Programming Fundamentals', 1);
INSERT INTO stg_oscar.modules VALUES (3, 'Marketing Principles', 2);

-- professors: 3 rows
INSERT INTO stg_oscar.professors VALUES (1, 'John', 'Smith', 'john.smith@ccd.example', 1);
INSERT INTO stg_oscar.professors VALUES (2, 'Mary', 'Jones', 'mary.jones@ccd.example', 2);
INSERT INTO stg_oscar.professors VALUES (3, 'David', 'Brown', 'david.brown@ccd.example', 3);

-- students: 12 rows
INSERT INTO stg_oscar.students VALUES (5, 'Student5', 'Last5', 'student5@ccd.example');
INSERT INTO stg_oscar.students VALUES (6, 'Student6', 'Last6', 'student6@ccd.example');
INSERT INTO stg_oscar.students VALUES (7, 'Student7', 'Last7', 'student7@ccd.example');
INSERT INTO stg_oscar.students VALUES (8, 'Student8', 'Last8', 'student8@ccd.example');
INSERT INTO stg_oscar.students VALUES (9, 'Student9', 'Last9', 'student9@ccd.example');
INSERT INTO stg_oscar.students VALUES (10, 'Student10', 'Last10', 'student10@ccd.example');
INSERT INTO stg_oscar.students VALUES (1, 'Liam', 'O''Sullivan', 'liam.osullivan@mail.example');
INSERT INTO stg_oscar.students VALUES (2, 'Cian', 'Murphy', 'cian.murphy@mail.example');
INSERT INTO stg_oscar.students VALUES (3, 'Sean', 'Gallagher', 'sean.gallagher@mail.example');
INSERT INTO stg_oscar.students VALUES (4, 'Patrick', 'O''Brien', 'patrick.obrien@mail.example');
INSERT INTO stg_oscar.students VALUES (12, 'Test', 'Student', 'test12@student-test.example');
INSERT INTO stg_oscar.students VALUES (11, 'Test', 'Student', 'test12@student-test.example');

-- registration_period: 3 rows
INSERT INTO stg_oscar.registration_period VALUES (1, 'Autumn 2026', '2026-09-01', '2026-12-20');
INSERT INTO stg_oscar.registration_period VALUES (2, 'Spring 2027', '2027-01-10', '2027-05-30');
INSERT INTO stg_oscar.registration_period VALUES (3, 'Summer 2027', '2027-06-01', '2027-08-20');

-- groups: 5 rows
INSERT INTO stg_oscar.groups VALUES (1, 'G1', 'Mon 09:00', 'Room A', 1, 1);
INSERT INTO stg_oscar.groups VALUES (2, 'G2', 'Tue 10:00', 'Room B', 1, 2);
INSERT INTO stg_oscar.groups VALUES (3, 'G3', 'Wed 11:00', 'Room C', 2, 3);
INSERT INTO stg_oscar.groups VALUES (4, 'G4', 'Thu 12:00', 'Room D', 3, 1);
INSERT INTO stg_oscar.groups VALUES (5, 'G5', 'Fri 13:00', 'Room E', 2, 2);

-- enrollments: 22 rows
INSERT INTO stg_oscar.enrollments VALUES (1, 2, 1, '2026-09-05', 76.00);
INSERT INTO stg_oscar.enrollments VALUES (1, 3, 1, '2026-09-06', 71.00);
INSERT INTO stg_oscar.enrollments VALUES (2, 3, 1, '2026-09-05', 77.00);
INSERT INTO stg_oscar.enrollments VALUES (2, 4, 1, '2026-09-06', 72.00);
INSERT INTO stg_oscar.enrollments VALUES (3, 4, 1, '2026-09-05', 78.00);
INSERT INTO stg_oscar.enrollments VALUES (3, 5, 1, '2026-09-06', 73.00);
INSERT INTO stg_oscar.enrollments VALUES (4, 5, 1, '2026-09-05', 79.00);
INSERT INTO stg_oscar.enrollments VALUES (4, 1, 1, '2026-09-06', 74.00);
INSERT INTO stg_oscar.enrollments VALUES (5, 1, 1, '2026-09-05', 80.00);
INSERT INTO stg_oscar.enrollments VALUES (5, 2, 1, '2026-09-06', 75.00);
INSERT INTO stg_oscar.enrollments VALUES (6, 2, 1, '2026-09-05', 81.00);
INSERT INTO stg_oscar.enrollments VALUES (6, 3, 1, '2026-09-06', 76.00);
INSERT INTO stg_oscar.enrollments VALUES (7, 3, 1, '2026-09-05', 82.00);
INSERT INTO stg_oscar.enrollments VALUES (7, 4, 1, '2026-09-06', 77.00);
INSERT INTO stg_oscar.enrollments VALUES (8, 4, 1, '2026-09-05', 83.00);
INSERT INTO stg_oscar.enrollments VALUES (8, 5, 1, '2026-09-06', 78.00);
INSERT INTO stg_oscar.enrollments VALUES (9, 5, 1, '2026-09-05', 84.00);
INSERT INTO stg_oscar.enrollments VALUES (9, 1, 1, '2026-09-06', 79.00);
INSERT INTO stg_oscar.enrollments VALUES (10, 1, 1, '2026-09-05', 85.00);
INSERT INTO stg_oscar.enrollments VALUES (10, 2, 1, '2026-09-06', 80.00);
INSERT INTO stg_oscar.enrollments VALUES (1, 1, 1, '2026-09-01', 150.00);
INSERT INTO stg_oscar.enrollments VALUES (11, 1, 1, '2026-11-16', 90.00);

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_oscar.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_oscar.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_oscar.enrollments
    ADD CONSTRAINT enrollments_pkey PRIMARY KEY (student_id, group_id);

ALTER TABLE ONLY stg_oscar.groups
    ADD CONSTRAINT groups_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_oscar.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_oscar.prerequisites
    ADD CONSTRAINT prerequisites_pkey PRIMARY KEY (course_id, prerequisite_course_id);

ALTER TABLE ONLY stg_oscar.professors
    ADD CONSTRAINT professors_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_oscar.registration_period
    ADD CONSTRAINT registration_period_pkey PRIMARY KEY (period_id);

ALTER TABLE ONLY stg_oscar.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);

COMMIT;
