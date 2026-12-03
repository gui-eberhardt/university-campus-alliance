-- =====================================================================
-- University Campus Alliance - STAGING: mile
-- Owner: Mile
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_mile in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : departments, courses, periods, modules, module_prerequisites, professors, students, class_groups, student_group_registrations
-- Tables excluded : grade_audit (OLTP audit log)
-- Rows loaded     : 206
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_mile CASCADE;
CREATE SCHEMA stg_mile;
COMMENT ON SCHEMA stg_mile IS 'Staging (raw copy) of mile''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_mile.departments (
    department_id integer NOT NULL,
    department_name character varying NOT NULL,
    department_code character varying NOT NULL,
    campus character varying
);

CREATE TABLE stg_mile.courses (
    course_id integer NOT NULL,
    course_code character varying NOT NULL,
    course_name character varying NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_mile.periods (
    period_id integer NOT NULL,
    course_id integer NOT NULL,
    period_code character varying NOT NULL,
    period_name character varying NOT NULL,
    academic_year integer NOT NULL
);

CREATE TABLE stg_mile.modules (
    module_id integer NOT NULL,
    period_id integer NOT NULL,
    module_code character varying NOT NULL,
    module_name character varying NOT NULL,
    credits integer NOT NULL,
    CONSTRAINT chk_modules_credits CHECK ((credits > 0))
);

CREATE TABLE stg_mile.module_prerequisites (
    module_id integer NOT NULL,
    prerequisite_module_id integer NOT NULL,
    CONSTRAINT chk_not_own_prerequisite CHECK ((module_id <> prerequisite_module_id))
);

CREATE TABLE stg_mile.professors (
    professor_id integer NOT NULL,
    professor_code character varying NOT NULL,
    first_name character varying NOT NULL,
    last_name character varying NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_mile.students (
    student_id integer NOT NULL,
    student_code character varying NOT NULL,
    student_firstname character varying NOT NULL,
    student_lastname character varying NOT NULL,
    email character varying NOT NULL,
    phone_number character varying(20) NOT NULL,
    enrolled_date timestamp without time zone
);

CREATE TABLE stg_mile.class_groups (
    class_group_id integer NOT NULL,
    module_id integer NOT NULL,
    professor_id integer NOT NULL,
    group_name character varying NOT NULL,
    day_of_week character varying,
    start_time time without time zone,
    end_time time without time zone,
    CONSTRAINT chk_group_day CHECK (((day_of_week IS NULL) OR ((day_of_week)::text = ANY ((ARRAY['Monday'::character varying, 'Tuesday'::character varying, 'Wednesday'::character varying, 'Thursday'::character varying, 'Friday'::character varying, 'Saturday'::character varying, 'Sunday'::character varying])::text[])))),
    CONSTRAINT chk_group_time CHECK (((start_time IS NULL) OR (end_time IS NULL) OR (start_time < end_time)))
);

CREATE TABLE stg_mile.student_group_registrations (
    registration_id integer NOT NULL,
    student_id integer NOT NULL,
    class_group_id integer NOT NULL,
    registration_date date NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    grade numeric(5,2),
    result_status character varying(10) DEFAULT 'pending'::character varying,
    CONSTRAINT chk_registration_status CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'cancelled'::character varying, 'completed'::character varying])::text[]))),
    CONSTRAINT chk_result_status CHECK (((result_status)::text = ANY ((ARRAY['pending'::character varying, 'passes'::character varying, 'failed'::character varying])::text[])))
);

-- 2. Data -------------------------------------------------------------

-- departments: 3 rows
INSERT INTO stg_mile.departments VALUES (1, 'Technical Studies', 'TECH', 'Main Campus');
INSERT INTO stg_mile.departments VALUES (2, 'Social Sciences', 'SOC', 'Main Campus');
INSERT INTO stg_mile.departments VALUES (3, 'Medical Sciences', 'MED', 'Health Campus');

-- courses: 6 rows
INSERT INTO stg_mile.courses VALUES (1, 'TECH-CS', 'Computer Science', 1);
INSERT INTO stg_mile.courses VALUES (2, 'TECH-IT', 'Information Technology', 1);
INSERT INTO stg_mile.courses VALUES (3, 'SOC-PSY', 'Psychology', 2);
INSERT INTO stg_mile.courses VALUES (4, 'SOC-SOC', 'Sociology', 2);
INSERT INTO stg_mile.courses VALUES (5, 'MED-NUR', 'Nursing', 3);
INSERT INTO stg_mile.courses VALUES (6, 'MED-MED', 'Medicine', 3);

-- periods: 12 rows
INSERT INTO stg_mile.periods VALUES (1, 1, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (2, 1, 'SEM2', 'Semester 2', 2026);
INSERT INTO stg_mile.periods VALUES (3, 2, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (4, 2, 'SEM2', 'Semester 2', 2026);
INSERT INTO stg_mile.periods VALUES (5, 3, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (6, 3, 'SEM2', 'Semester 2', 2026);
INSERT INTO stg_mile.periods VALUES (7, 4, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (8, 4, 'SEM2', 'Semester 2', 2026);
INSERT INTO stg_mile.periods VALUES (9, 5, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (10, 5, 'SEM2', 'Semester 2', 2026);
INSERT INTO stg_mile.periods VALUES (11, 6, 'SEM1', 'Semester 1', 2026);
INSERT INTO stg_mile.periods VALUES (12, 6, 'SEM2', 'Semester 2', 2026);

-- modules: 48 rows
INSERT INTO stg_mile.modules VALUES (1, 1, 'CS101', 'Programming Fundamentals', 5);
INSERT INTO stg_mile.modules VALUES (2, 1, 'CS102', 'Computer Systems', 5);
INSERT INTO stg_mile.modules VALUES (3, 1, 'CS103', 'Discrete Mathematics', 5);
INSERT INTO stg_mile.modules VALUES (4, 1, 'CS104', 'Introduction to Databases', 5);
INSERT INTO stg_mile.modules VALUES (5, 2, 'CS201', 'Object Oriented Programming', 5);
INSERT INTO stg_mile.modules VALUES (6, 2, 'CS202', 'Data Structures', 5);
INSERT INTO stg_mile.modules VALUES (7, 2, 'CS203', 'Web Development', 5);
INSERT INTO stg_mile.modules VALUES (8, 2, 'CS204', 'Database Design', 5);
INSERT INTO stg_mile.modules VALUES (9, 3, 'IT101', 'IT Fundamentals', 5);
INSERT INTO stg_mile.modules VALUES (10, 3, 'IT102', 'Networking Basics', 5);
INSERT INTO stg_mile.modules VALUES (11, 3, 'IT103', 'Operating Systems', 5);
INSERT INTO stg_mile.modules VALUES (12, 3, 'IT104', 'Technical Support', 5);
INSERT INTO stg_mile.modules VALUES (13, 4, 'IT201', 'Network Administration', 5);
INSERT INTO stg_mile.modules VALUES (14, 4, 'IT202', 'Cybersecurity Fundamentals', 5);
INSERT INTO stg_mile.modules VALUES (15, 4, 'IT203', 'Cloud Computing', 5);
INSERT INTO stg_mile.modules VALUES (16, 4, 'IT204', 'Systems Analysis', 5);
INSERT INTO stg_mile.modules VALUES (17, 5, 'PSY101', 'Introduction to Psychology', 4);
INSERT INTO stg_mile.modules VALUES (18, 5, 'PSY102', 'Developmental Psychology', 4);
INSERT INTO stg_mile.modules VALUES (19, 5, 'PSY103', 'Research Methods', 4);
INSERT INTO stg_mile.modules VALUES (20, 5, 'PSY104', 'Social Psychology', 4);
INSERT INTO stg_mile.modules VALUES (21, 6, 'PSY201', 'Cognitive Psychology', 4);
INSERT INTO stg_mile.modules VALUES (22, 6, 'PSY202', 'Psychological Assessment', 4);
INSERT INTO stg_mile.modules VALUES (23, 6, 'PSY203', 'Abnormal Psychology', 4);
INSERT INTO stg_mile.modules VALUES (24, 6, 'PSY204', 'Personality Psychology', 4);
INSERT INTO stg_mile.modules VALUES (25, 7, 'SOC101', 'Introduction to Sociology', 4);
INSERT INTO stg_mile.modules VALUES (26, 7, 'SOC102', 'Social Institutions', 4);
INSERT INTO stg_mile.modules VALUES (27, 7, 'SOC103', 'Sociological Research', 4);
INSERT INTO stg_mile.modules VALUES (28, 7, 'SOC104', 'Culture and Society', 4);
INSERT INTO stg_mile.modules VALUES (29, 8, 'SOC201', 'Social Inequality', 4);
INSERT INTO stg_mile.modules VALUES (30, 8, 'SOC202', 'Criminology', 4);
INSERT INTO stg_mile.modules VALUES (31, 8, 'SOC203', 'Community Studies', 4);
INSERT INTO stg_mile.modules VALUES (32, 8, 'SOC204', 'Contemporary Social Theory', 4);
INSERT INTO stg_mile.modules VALUES (33, 9, 'NUR101', 'Anatomy and Physiology', 4);
INSERT INTO stg_mile.modules VALUES (34, 9, 'NUR102', 'Nursing Fundamentals', 4);
INSERT INTO stg_mile.modules VALUES (35, 9, 'NUR103', 'Health and Safety', 4);
INSERT INTO stg_mile.modules VALUES (36, 9, 'NUR104', 'Patient Communication', 4);
INSERT INTO stg_mile.modules VALUES (37, 10, 'NUR201', 'Clinical Nursing', 4);
INSERT INTO stg_mile.modules VALUES (38, 10, 'NUR202', 'Pharmacology Basics', 4);
INSERT INTO stg_mile.modules VALUES (39, 10, 'NUR203', 'Medical Surgical Nursing', 4);
INSERT INTO stg_mile.modules VALUES (40, 10, 'NUR204', 'Community Health', 4);
INSERT INTO stg_mile.modules VALUES (41, 11, 'MED101', 'Human Anatomy', 4);
INSERT INTO stg_mile.modules VALUES (42, 11, 'MED102', 'Medical Biology', 4);
INSERT INTO stg_mile.modules VALUES (43, 11, 'MED103', 'Clinical Foundations', 4);
INSERT INTO stg_mile.modules VALUES (44, 11, 'MED104', 'Medical Ethics', 4);
INSERT INTO stg_mile.modules VALUES (45, 12, 'MED201', 'Physiology', 4);
INSERT INTO stg_mile.modules VALUES (46, 12, 'MED202', 'Pathology Fundamentals', 4);
INSERT INTO stg_mile.modules VALUES (47, 12, 'MED203', 'Clinical Skills', 4);
INSERT INTO stg_mile.modules VALUES (48, 12, 'MED204', 'Pharmacology', 4);

-- module_prerequisites: 24 rows
INSERT INTO stg_mile.module_prerequisites VALUES (5, 1);
INSERT INTO stg_mile.module_prerequisites VALUES (6, 2);
INSERT INTO stg_mile.module_prerequisites VALUES (7, 3);
INSERT INTO stg_mile.module_prerequisites VALUES (8, 4);
INSERT INTO stg_mile.module_prerequisites VALUES (13, 9);
INSERT INTO stg_mile.module_prerequisites VALUES (14, 10);
INSERT INTO stg_mile.module_prerequisites VALUES (15, 11);
INSERT INTO stg_mile.module_prerequisites VALUES (16, 12);
INSERT INTO stg_mile.module_prerequisites VALUES (21, 17);
INSERT INTO stg_mile.module_prerequisites VALUES (22, 18);
INSERT INTO stg_mile.module_prerequisites VALUES (23, 19);
INSERT INTO stg_mile.module_prerequisites VALUES (24, 20);
INSERT INTO stg_mile.module_prerequisites VALUES (29, 25);
INSERT INTO stg_mile.module_prerequisites VALUES (30, 26);
INSERT INTO stg_mile.module_prerequisites VALUES (31, 27);
INSERT INTO stg_mile.module_prerequisites VALUES (32, 28);
INSERT INTO stg_mile.module_prerequisites VALUES (37, 33);
INSERT INTO stg_mile.module_prerequisites VALUES (38, 34);
INSERT INTO stg_mile.module_prerequisites VALUES (39, 35);
INSERT INTO stg_mile.module_prerequisites VALUES (40, 36);
INSERT INTO stg_mile.module_prerequisites VALUES (45, 41);
INSERT INTO stg_mile.module_prerequisites VALUES (46, 42);
INSERT INTO stg_mile.module_prerequisites VALUES (47, 43);
INSERT INTO stg_mile.module_prerequisites VALUES (48, 44);

-- professors: 5 rows
INSERT INTO stg_mile.professors VALUES (1, 'UP001', 'Luis', 'Thompson', 1);
INSERT INTO stg_mile.professors VALUES (2, 'UP002', 'Clara', 'Maguire', 1);
INSERT INTO stg_mile.professors VALUES (3, 'UP003', 'Clara', 'Costa', 2);
INSERT INTO stg_mile.professors VALUES (4, 'UP004', 'Marina', 'Silva', 3);
INSERT INTO stg_mile.professors VALUES (5, 'UP005', 'Barry', 'Sexton', 3);

-- students: 20 rows
INSERT INTO stg_mile.students VALUES (15, 'UDS015', 'Ethan', 'Reid', 'EthanReid.UDS015@university.example', '353000054209', '2026-09-09 11:25:00');
INSERT INTO stg_mile.students VALUES (1, 'UDS001', 'Alex', 'Murphy', 'AlexMurphy.UDS001@university.example', '353000159001', '2026-09-01 09:01:00');
INSERT INTO stg_mile.students VALUES (2, 'UDS002', 'Sofia', 'Kelly', 'SofiaKelly.UDS002@university.example', '353000752002', '2026-09-01 09:30:00');
INSERT INTO stg_mile.students VALUES (3, 'UDS003', 'Ava', 'Brennan', 'AvaBrennan.UDS003@university.example', '353000214016', '2026-09-01 10:10:00');
INSERT INTO stg_mile.students VALUES (4, 'UDS004', 'Jack', 'Fitzgerald', 'JackFitzgerald.UDS004@university.example', '353000950015', '2026-09-01 11:40:00');
INSERT INTO stg_mile.students VALUES (5, 'UDS005', 'Ryan', 'Power', 'RyanPower.UDS005@university.example', '353000012617', '2026-09-02 09:00:00');
INSERT INTO stg_mile.students VALUES (6, 'UDS006', 'Chloe', 'Campbell', 'ChloeCampbell.UDS006@university.example', '353000014218', '2026-09-03 09:00:00');
INSERT INTO stg_mile.students VALUES (7, 'UDS007', 'Daniel', 'Byrne', 'DanielByrne.UDS007@university.example', '353001560003', '2026-09-03 10:15:00');
INSERT INTO stg_mile.students VALUES (8, 'UDS008', 'Emma', 'Walsh', 'EmmaWalsh.UDS008@university.example', '353000014704', '2026-09-04 09:15:00');
INSERT INTO stg_mile.students VALUES (9, 'UDS009', 'Noah', 'Ryan', 'NoahRyan.UDS009@university.example', '353000126005', '2026-09-04 11:55:00');
INSERT INTO stg_mile.students VALUES (10, 'UDS010', 'Olivia', 'Doyle', 'OliviaDoyle.UDS010@university.example', '353000125906', '2026-09-05 08:58:00');
INSERT INTO stg_mile.students VALUES (11, 'UDS011', 'Adam', 'Ward', 'AdamWard.UDS011@university.example', '353001236519', '2026-09-05 09:00:00');
INSERT INTO stg_mile.students VALUES (12, 'UDS012', 'Ella', 'Collins', 'EllaCollins.UDS012@university.example', '353000694020', '2026-09-06 09:10:00');
INSERT INTO stg_mile.students VALUES (13, 'UDS013', 'Lucas', 'McCarthy', 'LucasMcCarthy.UDS013@university.example', '353001230007', '2026-09-07 09:00:00');
INSERT INTO stg_mile.students VALUES (14, 'UDS014', 'Mia', 'Gallagher', 'MiaGallagher.UDS014@university.example', '353000125008', '2026-09-08 09:30:00');
INSERT INTO stg_mile.students VALUES (16, 'UDS016', 'Amelia', 'Moore', 'AmeliaMoore.UDS016@university.example', '353000156010', '2026-09-10 09:01:00');
INSERT INTO stg_mile.students VALUES (17, 'UDS017', 'Leo', 'Quinn', 'LeoQuinn.UDS017@university.example', '353000951011', '2026-09-11 09:15:00');
INSERT INTO stg_mile.students VALUES (18, 'UDS018', 'Grace', 'Clarke', 'GraceClarke.UDS018@university.example', '353000550012', '2026-09-11 10:00:00');
INSERT INTO stg_mile.students VALUES (19, 'UDS019', 'Oscar', 'Dunne', 'OscarDunne.UDS019@university.example', '353006590013', '2026-09-11 11:30:00');
INSERT INTO stg_mile.students VALUES (20, 'UDS020', 'Isla', 'Hayes', 'IslaHayes.UDS020@university.example', '353000077014', '2026-09-12 11:00:00');

-- class_groups: 48 rows
INSERT INTO stg_mile.class_groups VALUES (1, 1, 1, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (2, 2, 2, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (3, 3, 1, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (4, 4, 2, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (5, 5, 1, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (6, 6, 2, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (7, 7, 1, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (8, 8, 2, 'Group A', 'Friday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (9, 9, 1, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (10, 10, 2, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (11, 11, 1, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (12, 12, 2, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (13, 13, 1, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (14, 14, 2, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (15, 15, 1, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (16, 16, 2, 'Group A', 'Friday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (17, 17, 3, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (18, 18, 3, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (19, 19, 3, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (20, 20, 3, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (21, 21, 3, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (22, 22, 3, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (23, 23, 3, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (24, 24, 3, 'Group A', 'Friday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (25, 25, 3, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (26, 26, 3, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (27, 27, 3, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (28, 28, 3, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (29, 29, 3, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (30, 30, 3, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (31, 31, 3, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (32, 32, 3, 'Group A', 'Friday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (33, 33, 4, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (34, 34, 5, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (35, 35, 4, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (36, 36, 5, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (37, 37, 4, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (38, 38, 5, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (39, 39, 4, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (40, 40, 5, 'Group A', 'Friday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (41, 41, 4, 'Group A', 'Monday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (42, 42, 5, 'Group A', 'Tuesday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (43, 43, 4, 'Group A', 'Wednesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (44, 44, 5, 'Group A', 'Thursday', '11:00:00', '12:00:00');
INSERT INTO stg_mile.class_groups VALUES (45, 45, 4, 'Group A', 'Monday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (46, 46, 5, 'Group A', 'Tuesday', '09:00:00', '10:00:00');
INSERT INTO stg_mile.class_groups VALUES (47, 47, 4, 'Group A', 'Wednesday', '13:00:00', '14:00:00');
INSERT INTO stg_mile.class_groups VALUES (48, 48, 5, 'Group A', 'Friday', '11:00:00', '12:00:00');

-- student_group_registrations: 40 rows
INSERT INTO stg_mile.student_group_registrations VALUES (2, 1, 5, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (4, 2, 6, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (5, 3, 3, '2026-09-01', 'completed', 86.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (6, 3, 7, '2027-01-10', 'completed', 91.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (7, 4, 4, '2026-09-01', 'completed', 75.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (8, 4, 8, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (9, 5, 9, '2026-09-01', 'completed', 78.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (10, 5, 13, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (11, 6, 10, '2026-09-01', 'completed', 83.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (12, 6, 14, '2027-01-10', 'completed', 88.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (13, 7, 11, '2026-09-01', 'completed', 69.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (14, 7, 15, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (15, 8, 12, '2026-09-01', 'completed', 92.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (16, 8, 16, '2027-01-10', 'completed', 85.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (17, 9, 17, '2026-09-01', 'completed', 80.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (18, 9, 21, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (19, 10, 18, '2026-09-01', 'completed', 74.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (20, 10, 22, '2027-01-10', 'completed', 89.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (21, 11, 19, '2026-09-01', 'completed', 87.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (22, 11, 23, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (23, 12, 25, '2026-09-01', 'completed', 77.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (24, 12, 29, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (25, 13, 26, '2026-09-01', 'completed', 84.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (26, 13, 30, '2027-01-10', 'completed', 90.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (27, 14, 27, '2026-09-01', 'completed', 73.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (28, 14, 31, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (29, 15, 33, '2026-09-01', 'completed', 82.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (30, 15, 37, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (31, 16, 34, '2026-09-01', 'completed', 88.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (32, 16, 38, '2027-01-10', 'completed', 79.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (33, 17, 35, '2026-09-01', 'completed', 91.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (34, 17, 39, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (35, 18, 41, '2026-09-01', 'completed', 76.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (36, 18, 45, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (37, 19, 42, '2026-09-01', 'completed', 85.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (38, 19, 46, '2027-01-10', 'completed', 93.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (39, 20, 43, '2026-09-01', 'completed', 71.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (40, 20, 47, '2027-01-10', 'active', NULL, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (1, 1, 1, '2026-09-01', 'completed', 90.00, 'pending');
INSERT INTO stg_mile.student_group_registrations VALUES (3, 2, 2, '2026-09-01', 'completed', 45.00, 'pending');

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_mile.class_groups
    ADD CONSTRAINT class_groups_pkey PRIMARY KEY (class_group_id);

ALTER TABLE ONLY stg_mile.courses
    ADD CONSTRAINT courses_course_code_key UNIQUE (course_code);

ALTER TABLE ONLY stg_mile.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_mile.departments
    ADD CONSTRAINT departments_department_code_key UNIQUE (department_code);

ALTER TABLE ONLY stg_mile.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_mile.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_mile.periods
    ADD CONSTRAINT periods_pkey PRIMARY KEY (period_id);

ALTER TABLE ONLY stg_mile.module_prerequisites
    ADD CONSTRAINT pk_module_prerequisites PRIMARY KEY (module_id, prerequisite_module_id);

ALTER TABLE ONLY stg_mile.professors
    ADD CONSTRAINT professors_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_mile.professors
    ADD CONSTRAINT professors_professor_code_key UNIQUE (professor_code);

ALTER TABLE ONLY stg_mile.student_group_registrations
    ADD CONSTRAINT student_group_registrations_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_mile.students
    ADD CONSTRAINT students_email_key UNIQUE (email);

ALTER TABLE ONLY stg_mile.students
    ADD CONSTRAINT students_phone_number_key UNIQUE (phone_number);

ALTER TABLE ONLY stg_mile.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_mile.students
    ADD CONSTRAINT students_student_code_key UNIQUE (student_code);

ALTER TABLE ONLY stg_mile.modules
    ADD CONSTRAINT uq_module_code_period UNIQUE (period_id, module_code);

ALTER TABLE ONLY stg_mile.class_groups
    ADD CONSTRAINT uq_module_group UNIQUE (module_id, group_name);

ALTER TABLE ONLY stg_mile.periods
    ADD CONSTRAINT uq_period_course_year UNIQUE (course_id, period_code, academic_year);

ALTER TABLE ONLY stg_mile.student_group_registrations
    ADD CONSTRAINT uq_student_group UNIQUE (student_id, class_group_id);

COMMIT;
