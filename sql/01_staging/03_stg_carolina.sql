-- =====================================================================
-- University Campus Alliance - STAGING: carolina
-- Owner: Carolina
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_carolina in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : department, subject, prerequisites, modules, teacher, student, group_class, registration
-- Tables excluded : grade_audit (OLTP audit log)
-- Rows loaded     : 68
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_carolina CASCADE;
CREATE SCHEMA stg_carolina;
COMMENT ON SCHEMA stg_carolina IS 'Staging (raw copy) of carolina''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_carolina.department (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    office_location character varying(100) NOT NULL
);

CREATE TABLE stg_carolina.subject (
    subject_id integer NOT NULL,
    subject_title character varying(100) NOT NULL,
    credits integer NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_carolina.prerequisites (
    requisite_subjectid integer NOT NULL,
    subject_id integer NOT NULL,
    CONSTRAINT ck_prerequisites_not_self CHECK ((requisite_subjectid <> subject_id))
);

CREATE TABLE stg_carolina.modules (
    modules_id integer NOT NULL,
    title character varying(100) NOT NULL,
    subject_id integer NOT NULL
);

CREATE TABLE stg_carolina.teacher (
    teacher_id integer NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    email_address character varying(120) NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_carolina.student (
    student_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    date_birth date NOT NULL,
    email_address character varying(120) NOT NULL,
    enrollment_date date NOT NULL
);

CREATE TABLE stg_carolina.group_class (
    group_id integer NOT NULL,
    day_week character varying(10) NOT NULL,
    locations character varying(100) NOT NULL,
    semester character varying(20) NOT NULL,
    capacity integer NOT NULL,
    start_time time without time zone,
    end_time time without time zone,
    modules_id integer NOT NULL,
    teacher_id integer NOT NULL,
    CONSTRAINT ck_group_capacity CHECK ((capacity > 0)),
    CONSTRAINT ck_group_day_week CHECK (((day_week)::text = ANY ((ARRAY['Monday'::character varying, 'Tuesday'::character varying, 'Wednesday'::character varying, 'Thursday'::character varying, 'Friday'::character varying, 'Saturday'::character varying, 'Sunday'::character varying])::text[]))),
    CONSTRAINT ck_group_time CHECK ((((start_time IS NULL) AND (end_time IS NULL)) OR ((start_time IS NOT NULL) AND (end_time IS NOT NULL) AND (end_time > start_time))))
);

CREATE TABLE stg_carolina.registration (
    registration_id integer NOT NULL,
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    start_date date,
    end_date date,
    grade numeric(5,2),
    CONSTRAINT ck_registration_dates CHECK ((end_date >= start_date)),
    CONSTRAINT ck_registration_grade CHECK (((grade >= (0)::numeric) AND (grade <= (100)::numeric)))
);

-- 2. Data -------------------------------------------------------------

-- department: 3 rows
INSERT INTO stg_carolina.department VALUES (1, 'Computer Science', 'Building A - Room 101');
INSERT INTO stg_carolina.department VALUES (2, 'Mathematics', 'Building B - Room 205');
INSERT INTO stg_carolina.department VALUES (3, 'Business Administration', 'Building C - Room 310');

-- subject: 6 rows
INSERT INTO stg_carolina.subject VALUES (1, 'Introduction to Programming', 4, 1);
INSERT INTO stg_carolina.subject VALUES (2, 'Data Structures', 4, 1);
INSERT INTO stg_carolina.subject VALUES (3, 'Databases', 3, 1);
INSERT INTO stg_carolina.subject VALUES (4, 'Calculus I', 4, 2);
INSERT INTO stg_carolina.subject VALUES (5, 'Linear Algebra', 3, 2);
INSERT INTO stg_carolina.subject VALUES (6, 'Financial Accounting', 3, 3);

-- prerequisites: 3 rows
INSERT INTO stg_carolina.prerequisites VALUES (1, 2);
INSERT INTO stg_carolina.prerequisites VALUES (2, 3);
INSERT INTO stg_carolina.prerequisites VALUES (4, 5);

-- modules: 8 rows
INSERT INTO stg_carolina.modules VALUES (1, 'Programming Basics', 1);
INSERT INTO stg_carolina.modules VALUES (2, 'Control Structures', 1);
INSERT INTO stg_carolina.modules VALUES (3, 'Lists and Trees', 2);
INSERT INTO stg_carolina.modules VALUES (4, 'Relational Model', 3);
INSERT INTO stg_carolina.modules VALUES (5, 'SQL Fundamentals', 3);
INSERT INTO stg_carolina.modules VALUES (6, 'Limits and Derivatives', 4);
INSERT INTO stg_carolina.modules VALUES (7, 'Vector Spaces', 5);
INSERT INTO stg_carolina.modules VALUES (8, 'Balance Sheets', 6);

-- teacher: 4 rows
INSERT INTO stg_carolina.teacher VALUES (1, 'Laura', 'Mendoza', 'laura.mendoza@faculty.example', 1);
INSERT INTO stg_carolina.teacher VALUES (2, 'Carlos', 'Rivera', 'carlos.rivera@faculty.example', 1);
INSERT INTO stg_carolina.teacher VALUES (3, 'Elena', 'Torres', 'elena.torres@faculty.example', 2);
INSERT INTO stg_carolina.teacher VALUES (4, 'Miguel', 'Castro', 'miguel.castro@faculty.example', 3);

-- student: 11 rows
INSERT INTO stg_carolina.student VALUES (1, 'Ana', 'Garcia', '2005-03-14', 'ana.garcia@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (2, 'Luis', 'Martinez', '2004-11-02', 'luis.martinez@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (3, 'Maria', 'Lopez', '2005-07-21', 'maria.lopez@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (4, 'Jorge', 'Sanchez', '2004-01-30', 'jorge.sanchez@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (5, 'Sofia', 'Ramirez', '2005-09-09', 'sofia.ramirez@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (6, 'Diego', 'Flores', '2004-05-17', 'diego.flores@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (7, 'Valentina', 'Herrera', '2005-12-05', 'valentina.herrera@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (8, 'Andres', 'Vargas', '2004-08-25', 'andres.vargas@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (9, 'Camila', 'Ortiz', '2005-02-11', 'camila.ortiz@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (10, 'Mateo', 'Rojas', '2004-10-19', 'mateo.rojas@students.example', '2025-08-15');
INSERT INTO stg_carolina.student VALUES (999, 'Maria', 'Gonzalez', '2000-05-10', 'maria.test999@example.com', '2026-09-01');

-- group_class: 6 rows
INSERT INTO stg_carolina.group_class VALUES (2, 'Wednesday', 'Room A-102', '2026-1', 25, NULL, NULL, 3, 2);
INSERT INTO stg_carolina.group_class VALUES (3, 'Tuesday', 'Room B-201', '2025-2', 30, NULL, NULL, 6, 3);
INSERT INTO stg_carolina.group_class VALUES (4, 'Thursday', 'Room C-301', '2025-2', 35, NULL, NULL, 8, 4);
INSERT INTO stg_carolina.group_class VALUES (5, 'Friday', 'Room A-103', '2026-2', 25, NULL, NULL, 4, 1);
INSERT INTO stg_carolina.group_class VALUES (6, 'Monday', 'Room B-202', '2026-1', 30, NULL, NULL, 7, 3);
INSERT INTO stg_carolina.group_class VALUES (1, 'Monday', 'Room A-101', '2025-2', 7, NULL, NULL, 1, 1);

-- registration: 27 rows
INSERT INTO stg_carolina.registration VALUES (1, 1, 1, '2025-08-25', '2025-12-12', 85.50);
INSERT INTO stg_carolina.registration VALUES (2, 2, 1, '2025-08-25', '2025-12-12', 92.00);
INSERT INTO stg_carolina.registration VALUES (3, 3, 1, '2025-08-25', '2025-12-12', 78.25);
INSERT INTO stg_carolina.registration VALUES (5, 5, 1, '2025-08-25', '2025-12-12', 95.50);
INSERT INTO stg_carolina.registration VALUES (6, 6, 1, '2025-08-25', '2025-12-12', 70.00);
INSERT INTO stg_carolina.registration VALUES (7, 9, 1, '2025-08-25', '2025-12-12', 81.75);
INSERT INTO stg_carolina.registration VALUES (8, 2, 3, '2025-08-25', '2025-12-12', 89.00);
INSERT INTO stg_carolina.registration VALUES (9, 5, 3, '2025-08-25', '2025-12-12', 76.50);
INSERT INTO stg_carolina.registration VALUES (10, 7, 3, '2025-08-25', '2025-12-12', 93.25);
INSERT INTO stg_carolina.registration VALUES (11, 8, 3, '2025-08-25', '2025-12-12', 84.00);
INSERT INTO stg_carolina.registration VALUES (12, 10, 3, '2025-08-25', '2025-12-12', 72.50);
INSERT INTO stg_carolina.registration VALUES (13, 6, 4, '2025-08-25', '2025-12-12', 80.00);
INSERT INTO stg_carolina.registration VALUES (14, 7, 4, '2025-08-25', '2025-12-12', 90.50);
INSERT INTO stg_carolina.registration VALUES (15, 9, 4, '2025-08-25', '2025-12-12', 86.75);
INSERT INTO stg_carolina.registration VALUES (16, 10, 4, '2025-08-25', '2025-12-12', 74.00);
INSERT INTO stg_carolina.registration VALUES (17, 1, 2, '2026-01-26', '2026-05-29', 87.50);
INSERT INTO stg_carolina.registration VALUES (18, 2, 2, '2026-01-26', '2026-05-29', 94.00);
INSERT INTO stg_carolina.registration VALUES (19, 3, 2, '2026-01-26', '2026-05-29', 79.50);
INSERT INTO stg_carolina.registration VALUES (20, 4, 2, '2026-01-26', '2026-05-29', 83.25);
INSERT INTO stg_carolina.registration VALUES (21, 2, 6, '2026-01-26', '2026-05-29', 91.00);
INSERT INTO stg_carolina.registration VALUES (22, 5, 6, '2026-01-26', '2026-05-29', 82.50);
INSERT INTO stg_carolina.registration VALUES (23, 7, 6, '2026-01-26', '2026-05-29', 96.00);
INSERT INTO stg_carolina.registration VALUES (24, 8, 6, '2026-01-26', '2026-05-29', 77.75);
INSERT INTO stg_carolina.registration VALUES (25, 1, 5, '2026-08-31', NULL, NULL);
INSERT INTO stg_carolina.registration VALUES (26, 2, 5, '2026-08-31', NULL, NULL);
INSERT INTO stg_carolina.registration VALUES (27, 3, 5, '2026-08-31', NULL, NULL);
INSERT INTO stg_carolina.registration VALUES (4, 4, 1, '2025-08-25', '2025-12-12', 92.00);

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_carolina.department
    ADD CONSTRAINT department_department_name_key UNIQUE (department_name);

ALTER TABLE ONLY stg_carolina.department
    ADD CONSTRAINT department_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_carolina.group_class
    ADD CONSTRAINT group_class_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_carolina.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (modules_id);

ALTER TABLE ONLY stg_carolina.prerequisites
    ADD CONSTRAINT pk_prerequisites PRIMARY KEY (requisite_subjectid, subject_id);

ALTER TABLE ONLY stg_carolina.registration
    ADD CONSTRAINT registration_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_carolina.student
    ADD CONSTRAINT student_email_address_key UNIQUE (email_address);

ALTER TABLE ONLY stg_carolina.student
    ADD CONSTRAINT student_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_carolina.subject
    ADD CONSTRAINT subject_pkey PRIMARY KEY (subject_id);

ALTER TABLE ONLY stg_carolina.teacher
    ADD CONSTRAINT teacher_email_address_key UNIQUE (email_address);

ALTER TABLE ONLY stg_carolina.teacher
    ADD CONSTRAINT teacher_pkey PRIMARY KEY (teacher_id);

ALTER TABLE ONLY stg_carolina.registration
    ADD CONSTRAINT uq_registration_student_group UNIQUE (student_id, group_id);

COMMIT;
