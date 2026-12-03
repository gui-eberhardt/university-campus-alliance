-- =====================================================================
-- University Campus Alliance - STAGING: rogelio
-- Owner: Rogelio
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_rogelio in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : departments, courses, course_prerequisites, modules, professors, students, class_groups, registrations
-- Tables excluded : grade_audit (OLTP audit log), attendance_log (200,000 synthetic rows from the Assessment 1 index test)
-- Rows loaded     : 63
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_rogelio CASCADE;
CREATE SCHEMA stg_rogelio;
COMMENT ON SCHEMA stg_rogelio IS 'Staging (raw copy) of rogelio''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_rogelio.departments (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    building character varying(50) NOT NULL,
    phone character varying(20)
);

CREATE TABLE stg_rogelio.courses (
    course_id integer NOT NULL,
    course_code character varying(10) NOT NULL,
    title character varying(100) NOT NULL,
    credits integer NOT NULL,
    department_id integer NOT NULL,
    CONSTRAINT chk_courses_credits CHECK ((credits > 0))
);

CREATE TABLE stg_rogelio.course_prerequisites (
    course_id integer NOT NULL,
    prerequisite_course_id integer NOT NULL,
    CONSTRAINT chk_prereq_not_self CHECK ((course_id <> prerequisite_course_id))
);

CREATE TABLE stg_rogelio.modules (
    module_id integer NOT NULL,
    module_code character varying(10) NOT NULL,
    title character varying(100) NOT NULL,
    credits integer NOT NULL,
    course_id integer NOT NULL,
    CONSTRAINT chk_modules_credits CHECK ((credits > 0))
);

CREATE TABLE stg_rogelio.professors (
    professor_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_rogelio.students (
    student_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    enrollment_date date DEFAULT CURRENT_DATE NOT NULL
);

CREATE TABLE stg_rogelio.class_groups (
    group_id integer NOT NULL,
    group_code character varying(10) NOT NULL,
    day_of_week character varying(10) NOT NULL,
    start_time time without time zone NOT NULL,
    location character varying(50) NOT NULL,
    semester character varying(20) NOT NULL,
    module_id integer NOT NULL,
    professor_id integer NOT NULL,
    CONSTRAINT chk_class_groups_day CHECK (((day_of_week)::text = ANY ((ARRAY['Monday'::character varying, 'Tuesday'::character varying, 'Wednesday'::character varying, 'Thursday'::character varying, 'Friday'::character varying, 'Saturday'::character varying])::text[])))
);

CREATE TABLE stg_rogelio.registrations (
    registration_id integer NOT NULL,
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    registration_date date DEFAULT CURRENT_DATE NOT NULL,
    grade numeric(5,2),
    CONSTRAINT chk_registrations_grade CHECK (((grade >= (0)::numeric) AND (grade <= (100)::numeric)))
);

-- 2. Data -------------------------------------------------------------

-- departments: 3 rows
INSERT INTO stg_rogelio.departments VALUES (1, 'Computer Science', 'Building A', '555-1001');
INSERT INTO stg_rogelio.departments VALUES (2, 'Mathematics', 'Building B', '555-1002');
INSERT INTO stg_rogelio.departments VALUES (3, 'Business', 'Building C', NULL);

-- courses: 5 rows
INSERT INTO stg_rogelio.courses VALUES (1, 'CS101', 'Introduction to Programming', 6, 1);
INSERT INTO stg_rogelio.courses VALUES (2, 'CS201', 'Databases', 6, 1);
INSERT INTO stg_rogelio.courses VALUES (3, 'CS301', 'Software Engineering', 6, 1);
INSERT INTO stg_rogelio.courses VALUES (4, 'MATH101', 'Calculus I', 6, 2);
INSERT INTO stg_rogelio.courses VALUES (5, 'BUS101', 'Principles of Management', 4, 3);

-- course_prerequisites: 3 rows
INSERT INTO stg_rogelio.course_prerequisites VALUES (2, 1);
INSERT INTO stg_rogelio.course_prerequisites VALUES (2, 4);
INSERT INTO stg_rogelio.course_prerequisites VALUES (3, 2);

-- modules: 7 rows
INSERT INTO stg_rogelio.modules VALUES (1, 'CS101-M1', 'Python Basics', 3, 1);
INSERT INTO stg_rogelio.modules VALUES (2, 'CS101-M2', 'Control Structures', 3, 1);
INSERT INTO stg_rogelio.modules VALUES (3, 'CS201-M1', 'ER Modelling', 3, 2);
INSERT INTO stg_rogelio.modules VALUES (4, 'CS201-M2', 'SQL with PostgreSQL', 3, 2);
INSERT INTO stg_rogelio.modules VALUES (5, 'CS301-M1', 'Agile Methods', 6, 3);
INSERT INTO stg_rogelio.modules VALUES (6, 'MAT101-M1', 'Limits and Derivatives', 6, 4);
INSERT INTO stg_rogelio.modules VALUES (7, 'BUS101-M1', 'Management Foundations', 4, 5);

-- professors: 4 rows
INSERT INTO stg_rogelio.professors VALUES (1, 'Arturo', 'Ramirez', 'arturo.ramirez@uni.example', 1);
INSERT INTO stg_rogelio.professors VALUES (2, 'Laura', 'Gomez', 'laura.gomez@uni.example', 1);
INSERT INTO stg_rogelio.professors VALUES (3, 'Carlos', 'Mendez', 'carlos.mendez@uni.example', 2);
INSERT INTO stg_rogelio.professors VALUES (4, 'Sofia', 'Torres', 'sofia.torres@uni.example', 3);

-- students: 10 rows
INSERT INTO stg_rogelio.students VALUES (1, 'Rafael', 'Torres', 'rafael.torres@uni.example', '2026-01-15');
INSERT INTO stg_rogelio.students VALUES (2, 'Maria', 'Lopez', 'maria.lopez@uni.example', '2026-01-15');
INSERT INTO stg_rogelio.students VALUES (3, 'Jose', 'Hernandez', 'jose.hernandez@uni.example', '2026-01-15');
INSERT INTO stg_rogelio.students VALUES (4, 'Ana', 'Castro', 'ana.castro@uni.example', '2026-01-16');
INSERT INTO stg_rogelio.students VALUES (5, 'Luis', 'Perez', 'luis.perez@uni.example', '2026-01-16');
INSERT INTO stg_rogelio.students VALUES (6, 'Elena', 'Morales', 'elena.morales@uni.example', '2026-01-16');
INSERT INTO stg_rogelio.students VALUES (7, 'Diego', 'Vargas', 'diego.vargas@uni.example', '2026-01-17');
INSERT INTO stg_rogelio.students VALUES (8, 'Paula', 'Rios', 'paula.rios@uni.example', '2026-01-17');
INSERT INTO stg_rogelio.students VALUES (9, 'Andres', 'Silva', 'andres.silva@uni.example', '2026-01-18');
INSERT INTO stg_rogelio.students VALUES (10, 'Camila', 'Reyes', 'camila.reyes@uni.example', '2026-01-18');

-- class_groups: 8 rows
INSERT INTO stg_rogelio.class_groups VALUES (1, 'G1', 'Monday', '08:00:00', 'Lab 1', '2026-1', 1, 2);
INSERT INTO stg_rogelio.class_groups VALUES (2, 'G2', 'Tuesday', '10:00:00', 'Lab 2', '2026-1', 1, 2);
INSERT INTO stg_rogelio.class_groups VALUES (3, 'G1', 'Wednesday', '08:00:00', 'Lab 3', '2026-1', 6, 3);
INSERT INTO stg_rogelio.class_groups VALUES (4, 'G1', 'Thursday', '14:00:00', 'Room 305', '2026-1', 7, 4);
INSERT INTO stg_rogelio.class_groups VALUES (5, 'G1', 'Monday', '08:00:00', 'Lab 3', '2026-2', 3, 1);
INSERT INTO stg_rogelio.class_groups VALUES (6, 'G1', 'Wednesday', '10:00:00', 'Lab 3', '2026-2', 4, 1);
INSERT INTO stg_rogelio.class_groups VALUES (7, 'G1', 'Friday', '09:00:00', 'Lab 1', '2026-2', 2, 2);
INSERT INTO stg_rogelio.class_groups VALUES (8, 'G1', 'Thursday', '16:00:00', 'Room 305', '2026-2', 7, 4);

-- registrations: 23 rows
INSERT INTO stg_rogelio.registrations VALUES (1, 1, 1, '2026-01-20', 92.50);
INSERT INTO stg_rogelio.registrations VALUES (2, 1, 3, '2026-01-20', 85.00);
INSERT INTO stg_rogelio.registrations VALUES (3, 1, 5, '2026-07-20', NULL);
INSERT INTO stg_rogelio.registrations VALUES (4, 1, 6, '2026-07-20', NULL);
INSERT INTO stg_rogelio.registrations VALUES (5, 2, 1, '2026-01-21', 78.00);
INSERT INTO stg_rogelio.registrations VALUES (6, 2, 4, '2026-01-21', 88.25);
INSERT INTO stg_rogelio.registrations VALUES (7, 3, 2, '2026-01-21', 65.50);
INSERT INTO stg_rogelio.registrations VALUES (8, 3, 3, '2026-01-21', 71.00);
INSERT INTO stg_rogelio.registrations VALUES (9, 3, 5, '2026-07-21', NULL);
INSERT INTO stg_rogelio.registrations VALUES (10, 4, 2, '2026-01-22', 95.00);
INSERT INTO stg_rogelio.registrations VALUES (11, 4, 4, '2026-01-22', 90.00);
INSERT INTO stg_rogelio.registrations VALUES (12, 5, 1, '2026-01-22', 58.75);
INSERT INTO stg_rogelio.registrations VALUES (13, 5, 7, '2026-07-21', NULL);
INSERT INTO stg_rogelio.registrations VALUES (14, 6, 1, '2026-01-23', 82.00);
INSERT INTO stg_rogelio.registrations VALUES (15, 6, 3, '2026-01-23', 79.50);
INSERT INTO stg_rogelio.registrations VALUES (16, 7, 4, '2026-01-23', 76.50);
INSERT INTO stg_rogelio.registrations VALUES (17, 7, 7, '2026-07-22', NULL);
INSERT INTO stg_rogelio.registrations VALUES (18, 8, 2, '2026-01-24', 89.00);
INSERT INTO stg_rogelio.registrations VALUES (19, 8, 8, '2026-07-22', NULL);
INSERT INTO stg_rogelio.registrations VALUES (20, 9, 7, '2026-07-23', NULL);
INSERT INTO stg_rogelio.registrations VALUES (21, 9, 8, '2026-07-23', NULL);
INSERT INTO stg_rogelio.registrations VALUES (22, 10, 7, '2026-07-24', NULL);
INSERT INTO stg_rogelio.registrations VALUES (23, 10, 8, '2026-07-24', NULL);

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_rogelio.class_groups
    ADD CONSTRAINT class_groups_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_rogelio.courses
    ADD CONSTRAINT courses_course_code_key UNIQUE (course_code);

ALTER TABLE ONLY stg_rogelio.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_rogelio.departments
    ADD CONSTRAINT departments_department_name_key UNIQUE (department_name);

ALTER TABLE ONLY stg_rogelio.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_rogelio.modules
    ADD CONSTRAINT modules_module_code_key UNIQUE (module_code);

ALTER TABLE ONLY stg_rogelio.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_rogelio.course_prerequisites
    ADD CONSTRAINT pk_course_prerequisites PRIMARY KEY (course_id, prerequisite_course_id);

ALTER TABLE ONLY stg_rogelio.professors
    ADD CONSTRAINT professors_email_key UNIQUE (email);

ALTER TABLE ONLY stg_rogelio.professors
    ADD CONSTRAINT professors_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_rogelio.registrations
    ADD CONSTRAINT registrations_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_rogelio.students
    ADD CONSTRAINT students_email_key UNIQUE (email);

ALTER TABLE ONLY stg_rogelio.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_rogelio.class_groups
    ADD CONSTRAINT uq_class_groups_code UNIQUE (module_id, semester, group_code);

ALTER TABLE ONLY stg_rogelio.registrations
    ADD CONSTRAINT uq_registrations_student_group UNIQUE (student_id, group_id);

COMMIT;
