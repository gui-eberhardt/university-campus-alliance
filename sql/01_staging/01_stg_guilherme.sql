-- =====================================================================
-- University Campus Alliance - STAGING: guilherme
-- Owner: Guilherme
-- Source : the member's pgAdmin plain-SQL export (not published; data reproduced below, emails on reserved .example domains)
-- Target : schema stg_guilherme in database alliance_db
-- Rule   : raw copy - tables + data only. No triggers, functions, views,
--          foreign keys, grants or owners from the source system.
-- Tables kept     : departments, courses, course_prerequisites, modules, professors, students, registration_periods, class_groups, registrations, grades
-- Tables excluded : grade_audit (OLTP audit log)
-- Rows loaded     : 381
-- Run in pgAdmin  : connect to alliance_db, open this file, press F5.
--                   Safe to re-run: the schema is dropped and rebuilt.
-- =====================================================================

BEGIN;

DROP SCHEMA IF EXISTS stg_guilherme CASCADE;
CREATE SCHEMA stg_guilherme;
COMMENT ON SCHEMA stg_guilherme IS 'Staging (raw copy) of guilherme''s university_db';

-- 1. Tables (structure as in the source) ------------------------------

CREATE TABLE stg_guilherme.departments (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    building character varying(50) NOT NULL,
    phone character varying(20)
);

CREATE TABLE stg_guilherme.courses (
    course_id integer NOT NULL,
    course_code character varying(10) NOT NULL,
    title character varying(100) NOT NULL,
    credits integer NOT NULL,
    department_id integer NOT NULL,
    CONSTRAINT ck_courses_credits CHECK ((credits > 0))
);

CREATE TABLE stg_guilherme.course_prerequisites (
    course_id integer NOT NULL,
    prerequisite_course_id integer NOT NULL,
    min_grade numeric(5,2) DEFAULT 40 NOT NULL,
    CONSTRAINT ck_prereq_min_grade CHECK (((min_grade >= (0)::numeric) AND (min_grade <= (100)::numeric))),
    CONSTRAINT ck_prereq_not_self CHECK ((course_id <> prerequisite_course_id))
);

CREATE TABLE stg_guilherme.modules (
    module_id integer NOT NULL,
    module_code character varying(10) NOT NULL,
    title character varying(100) NOT NULL,
    course_id integer NOT NULL
);

CREATE TABLE stg_guilherme.professors (
    professor_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL,
    department_id integer NOT NULL
);

CREATE TABLE stg_guilherme.students (
    student_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    email character varying(120) NOT NULL,
    enrollment_date date DEFAULT CURRENT_DATE NOT NULL
);

CREATE TABLE stg_guilherme.registration_periods (
    period_id integer NOT NULL,
    semester character varying(30) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    CONSTRAINT ck_periods_dates CHECK ((end_date > start_date))
);

CREATE TABLE stg_guilherme.class_groups (
    group_id integer NOT NULL,
    schedule character varying(50) NOT NULL,
    location character varying(50) NOT NULL,
    module_id integer NOT NULL,
    professor_id integer NOT NULL,
    period_id integer NOT NULL
);

CREATE TABLE stg_guilherme.registrations (
    registration_id integer NOT NULL,
    registration_date date DEFAULT CURRENT_DATE NOT NULL,
    status character varying(20) DEFAULT 'Registered'::character varying NOT NULL,
    student_id integer NOT NULL,
    group_id integer NOT NULL,
    CONSTRAINT ck_registrations_status CHECK (((status)::text = ANY ((ARRAY['Registered'::character varying, 'Completed'::character varying, 'Dropped'::character varying])::text[])))
);

CREATE TABLE stg_guilherme.grades (
    grade_id integer NOT NULL,
    grade_value numeric(5,2) NOT NULL,
    grade_date date NOT NULL,
    registration_id integer NOT NULL,
    CONSTRAINT ck_grades_value CHECK (((grade_value >= (0)::numeric) AND (grade_value <= (100)::numeric)))
);

-- 2. Data -------------------------------------------------------------

-- departments: 3 rows
INSERT INTO stg_guilherme.departments VALUES (1, 'School of Computing', 'Tech Building', '01-555-0101');
INSERT INTO stg_guilherme.departments VALUES (2, 'School of Business', 'Liffey Building', '01-555-0102');
INSERT INTO stg_guilherme.departments VALUES (3, 'School of Marketing and Communications', 'Media Block', '01-555-0103');

-- courses: 5 rows
INSERT INTO stg_guilherme.courses VALUES (1, 'CS400', 'BSc in Computer Science', 240, 1);
INSERT INTO stg_guilherme.courses VALUES (2, 'DA400', 'BSc in Data Analytics', 240, 1);
INSERT INTO stg_guilherme.courses VALUES (3, 'BUS400', 'BA in Business', 240, 2);
INSERT INTO stg_guilherme.courses VALUES (4, 'ACC400', 'BA in Accounting', 240, 2);
INSERT INTO stg_guilherme.courses VALUES (5, 'DM400', 'BA in Digital Marketing', 240, 3);

-- course_prerequisites: 3 rows
INSERT INTO stg_guilherme.course_prerequisites VALUES (2, 1, 50.00);
INSERT INTO stg_guilherme.course_prerequisites VALUES (4, 3, 40.00);
INSERT INTO stg_guilherme.course_prerequisites VALUES (5, 3, 40.00);

-- modules: 15 rows
INSERT INTO stg_guilherme.modules VALUES (1, 'CS-PROG1', 'Programming Fundamentals', 1);
INSERT INTO stg_guilherme.modules VALUES (2, 'CS-DB1', 'Database Systems', 1);
INSERT INTO stg_guilherme.modules VALUES (3, 'CS-STAT1', 'Statistics', 1);
INSERT INTO stg_guilherme.modules VALUES (4, 'DA-STAT1', 'Statistics', 2);
INSERT INTO stg_guilherme.modules VALUES (5, 'DA-DB1', 'Database Systems', 2);
INSERT INTO stg_guilherme.modules VALUES (6, 'DA-VIS1', 'Data Visualisation', 2);
INSERT INTO stg_guilherme.modules VALUES (7, 'BUS-MGT1', 'Principles of Management', 3);
INSERT INTO stg_guilherme.modules VALUES (8, 'BUS-STAT1', 'Statistics', 3);
INSERT INTO stg_guilherme.modules VALUES (9, 'BUS-ETH1', 'Business Ethics', 3);
INSERT INTO stg_guilherme.modules VALUES (10, 'ACC-FIN1', 'Financial Accounting', 4);
INSERT INTO stg_guilherme.modules VALUES (11, 'ACC-STAT1', 'Statistics', 4);
INSERT INTO stg_guilherme.modules VALUES (12, 'ACC-ETH1', 'Business Ethics', 4);
INSERT INTO stg_guilherme.modules VALUES (13, 'DM-STR1', 'Digital Marketing Strategy', 5);
INSERT INTO stg_guilherme.modules VALUES (14, 'DM-VIS1', 'Data Visualisation', 5);
INSERT INTO stg_guilherme.modules VALUES (15, 'DM-ETH1', 'Business Ethics', 5);

-- professors: 8 rows
INSERT INTO stg_guilherme.professors VALUES (1, 'Patrick', 'OBrien', 'patrick.obrien@college.example', 1);
INSERT INTO stg_guilherme.professors VALUES (2, 'Helen', 'Murray', 'helen.murray@college.example', 1);
INSERT INTO stg_guilherme.professors VALUES (3, 'Rajesh', 'Nair', 'rajesh.nair@college.example', 1);
INSERT INTO stg_guilherme.professors VALUES (4, 'Carla', 'Mendes', 'carla.mendes@college.example', 2);
INSERT INTO stg_guilherme.professors VALUES (5, 'Thomas', 'Keane', 'thomas.keane@college.example', 2);
INSERT INTO stg_guilherme.professors VALUES (6, 'Fiona', 'Doherty', 'fiona.doherty@college.example', 2);
INSERT INTO stg_guilherme.professors VALUES (7, 'Nadia', 'Farouk', 'nadia.farouk@college.example', 3);
INSERT INTO stg_guilherme.professors VALUES (8, 'Stephen', 'Lowe', 'stephen.lowe@college.example', 3);

-- students: 40 rows
INSERT INTO stg_guilherme.students VALUES (1, 'Ana', 'Costa', 'ana.costa@student.example', '2025-08-25');
INSERT INTO stg_guilherme.students VALUES (2, 'Liam', 'Murphy', 'liam.murphy@student.example', '2025-08-26');
INSERT INTO stg_guilherme.students VALUES (3, 'Sofia', 'Rossi', 'sofia.rossi@student.example', '2025-08-27');
INSERT INTO stg_guilherme.students VALUES (4, 'Conor', 'Walsh', 'conor.walsh@student.example', '2025-08-28');
INSERT INTO stg_guilherme.students VALUES (5, 'Mei', 'Chen', 'mei.chen@student.example', '2025-08-29');
INSERT INTO stg_guilherme.students VALUES (6, 'Lucas', 'Pereira', 'lucas.pereira@student.example', '2025-08-30');
INSERT INTO stg_guilherme.students VALUES (7, 'Aoife', 'Byrne', 'aoife.byrne@student.example', '2025-08-31');
INSERT INTO stg_guilherme.students VALUES (8, 'Omar', 'Haddad', 'omar.haddad@student.example', '2025-08-25');
INSERT INTO stg_guilherme.students VALUES (9, 'Emma', 'Kelly', 'emma.kelly@student.example', '2025-08-26');
INSERT INTO stg_guilherme.students VALUES (10, 'Daniel', 'Novak', 'daniel.novak@student.example', '2025-08-27');
INSERT INTO stg_guilherme.students VALUES (11, 'Niamh', 'Doyle', 'niamh.doyle@student.example', '2025-08-28');
INSERT INTO stg_guilherme.students VALUES (12, 'Mateo', 'Garcia', 'mateo.garcia@student.example', '2025-08-29');
INSERT INTO stg_guilherme.students VALUES (13, 'Priya', 'Sharma', 'priya.sharma@student.example', '2025-08-30');
INSERT INTO stg_guilherme.students VALUES (14, 'Sean', 'Ryan', 'sean.ryan@student.example', '2025-08-31');
INSERT INTO stg_guilherme.students VALUES (15, 'Chloe', 'Dubois', 'chloe.dubois@student.example', '2025-08-25');
INSERT INTO stg_guilherme.students VALUES (16, 'Rafael', 'Silva', 'rafael.silva@student.example', '2025-08-26');
INSERT INTO stg_guilherme.students VALUES (17, 'Grace', 'McCarthy', 'grace.mccarthy@student.example', '2025-08-27');
INSERT INTO stg_guilherme.students VALUES (18, 'Yusuf', 'Yilmaz', 'yusuf.yilmaz@student.example', '2025-08-28');
INSERT INTO stg_guilherme.students VALUES (19, 'Ciara', 'Brennan', 'ciara.brennan@student.example', '2025-08-29');
INSERT INTO stg_guilherme.students VALUES (20, 'Tomas', 'Kowalski', 'tomas.kowalski@student.example', '2025-08-30');
INSERT INTO stg_guilherme.students VALUES (21, 'Isabel', 'Santos', 'isabel.santos@student.example', '2025-08-31');
INSERT INTO stg_guilherme.students VALUES (22, 'Patrick', 'Gallagher', 'patrick.gallagher@student.example', '2025-08-25');
INSERT INTO stg_guilherme.students VALUES (23, 'Hana', 'Tanaka', 'hana.tanaka@student.example', '2025-08-26');
INSERT INTO stg_guilherme.students VALUES (24, 'Oisin', 'Nolan', 'oisin.nolan@student.example', '2025-08-27');
INSERT INTO stg_guilherme.students VALUES (25, 'Laura', 'Fischer', 'laura.fischer@student.example', '2025-08-28');
INSERT INTO stg_guilherme.students VALUES (26, 'Kwame', 'Mensah', 'kwame.mensah@student.example', '2025-08-29');
INSERT INTO stg_guilherme.students VALUES (27, 'Sinead', 'Quinn', 'sinead.quinn@student.example', '2025-08-30');
INSERT INTO stg_guilherme.students VALUES (28, 'Pedro', 'Almeida', 'pedro.almeida@student.example', '2025-08-31');
INSERT INTO stg_guilherme.students VALUES (29, 'Katie', 'Hughes', 'katie.hughes@student.example', '2025-08-25');
INSERT INTO stg_guilherme.students VALUES (30, 'Ahmed', 'Rahman', 'ahmed.rahman@student.example', '2025-08-26');
INSERT INTO stg_guilherme.students VALUES (31, 'Roisin', 'Lynch', 'roisin.lynch@student.example', '2025-08-27');
INSERT INTO stg_guilherme.students VALUES (32, 'Marco', 'Bianchi', 'marco.bianchi@student.example', '2025-08-28');
INSERT INTO stg_guilherme.students VALUES (33, 'Jade', 'Moore', 'jade.moore@student.example', '2026-08-24');
INSERT INTO stg_guilherme.students VALUES (34, 'Eoin', 'Flynn', 'eoin.flynn@student.example', '2026-08-25');
INSERT INTO stg_guilherme.students VALUES (35, 'Mariam', 'Nasser', 'mariam.nasser@student.example', '2026-08-26');
INSERT INTO stg_guilherme.students VALUES (36, 'Felix', 'Weber', 'felix.weber@student.example', '2026-08-27');
INSERT INTO stg_guilherme.students VALUES (37, 'Orla', 'Healy', 'orla.healy@student.example', '2026-08-28');
INSERT INTO stg_guilherme.students VALUES (38, 'Diego', 'Torres', 'diego.torres@student.example', '2026-08-29');
INSERT INTO stg_guilherme.students VALUES (39, 'Aisling', 'Burke', 'aisling.burke@student.example', '2026-08-30');
INSERT INTO stg_guilherme.students VALUES (40, 'Ivan', 'Petrov', 'ivan.petrov@student.example', '2026-08-31');

-- registration_periods: 3 rows
INSERT INTO stg_guilherme.registration_periods VALUES (1, '2025-26 Semester 1', '2025-09-15', '2025-12-19');
INSERT INTO stg_guilherme.registration_periods VALUES (2, '2025-26 Semester 2', '2026-01-19', '2026-05-22');
INSERT INTO stg_guilherme.registration_periods VALUES (3, '2026-27 Semester 1', '2026-09-14', '2026-12-18');

-- class_groups: 33 rows
INSERT INTO stg_guilherme.class_groups VALUES (1, 'Fri 09:00-11:00', 'Lab 2', 1, 1, 1);
INSERT INTO stg_guilherme.class_groups VALUES (2, 'Thu 11:00-13:00', 'Room A101', 1, 2, 1);
INSERT INTO stg_guilherme.class_groups VALUES (3, 'Wed 14:00-16:00', 'Room A102', 2, 3, 1);
INSERT INTO stg_guilherme.class_groups VALUES (4, 'Tue 09:00-11:00', 'Lab 1', 2, 1, 1);
INSERT INTO stg_guilherme.class_groups VALUES (5, 'Mon 11:00-13:00', 'Room B102', 7, 4, 1);
INSERT INTO stg_guilherme.class_groups VALUES (6, 'Fri 11:00-13:00', 'Room B105', 7, 5, 1);
INSERT INTO stg_guilherme.class_groups VALUES (7, 'Thu 14:00-16:00', 'Hall B1', 7, 6, 1);
INSERT INTO stg_guilherme.class_groups VALUES (8, 'Wed 09:00-11:00', 'Room B101', 8, 4, 1);
INSERT INTO stg_guilherme.class_groups VALUES (9, 'Tue 11:00-13:00', 'Room B102', 8, 5, 1);
INSERT INTO stg_guilherme.class_groups VALUES (10, 'Mon 14:00-16:00', 'Room B105', 8, 6, 1);
INSERT INTO stg_guilherme.class_groups VALUES (11, 'Fri 14:00-16:00', 'Room A102', 2, 1, 2);
INSERT INTO stg_guilherme.class_groups VALUES (12, 'Thu 09:00-11:00', 'Lab 1', 3, 2, 2);
INSERT INTO stg_guilherme.class_groups VALUES (13, 'Wed 11:00-13:00', 'Lab 2', 3, 3, 2);
INSERT INTO stg_guilherme.class_groups VALUES (14, 'Tue 14:00-16:00', 'Room B105', 8, 4, 2);
INSERT INTO stg_guilherme.class_groups VALUES (15, 'Mon 09:00-11:00', 'Hall B1', 9, 5, 2);
INSERT INTO stg_guilherme.class_groups VALUES (16, 'Fri 09:00-11:00', 'Room B101', 9, 6, 2);
INSERT INTO stg_guilherme.class_groups VALUES (17, 'Thu 11:00-13:00', 'Room B102', 9, 4, 2);
INSERT INTO stg_guilherme.class_groups VALUES (18, 'Wed 14:00-16:00', 'Room A101', 1, 1, 3);
INSERT INTO stg_guilherme.class_groups VALUES (19, 'Tue 09:00-11:00', 'Room A102', 2, 2, 3);
INSERT INTO stg_guilherme.class_groups VALUES (20, 'Mon 11:00-13:00', 'Lab 1', 4, 3, 3);
INSERT INTO stg_guilherme.class_groups VALUES (21, 'Fri 11:00-13:00', 'Lab 2', 4, 1, 3);
INSERT INTO stg_guilherme.class_groups VALUES (22, 'Thu 14:00-16:00', 'Room A101', 5, 2, 3);
INSERT INTO stg_guilherme.class_groups VALUES (23, 'Wed 09:00-11:00', 'Room A102', 5, 3, 3);
INSERT INTO stg_guilherme.class_groups VALUES (24, 'Tue 11:00-13:00', 'Lab 1', 6, 1, 3);
INSERT INTO stg_guilherme.class_groups VALUES (25, 'Mon 14:00-16:00', 'Lab 2', 6, 2, 3);
INSERT INTO stg_guilherme.class_groups VALUES (26, 'Fri 14:00-16:00', 'Room B105', 7, 4, 3);
INSERT INTO stg_guilherme.class_groups VALUES (27, 'Thu 09:00-11:00', 'Hall B1', 8, 5, 3);
INSERT INTO stg_guilherme.class_groups VALUES (28, 'Wed 11:00-13:00', 'Room B101', 10, 6, 3);
INSERT INTO stg_guilherme.class_groups VALUES (29, 'Tue 14:00-16:00', 'Room B102', 11, 4, 3);
INSERT INTO stg_guilherme.class_groups VALUES (30, 'Mon 09:00-11:00', 'Room B105', 12, 5, 3);
INSERT INTO stg_guilherme.class_groups VALUES (31, 'Fri 09:00-11:00', 'Room C202', 13, 7, 3);
INSERT INTO stg_guilherme.class_groups VALUES (32, 'Thu 11:00-13:00', 'Studio M1', 14, 8, 3);
INSERT INTO stg_guilherme.class_groups VALUES (33, 'Wed 14:00-16:00', 'Studio M2', 15, 7, 3);

-- registrations: 175 rows
INSERT INTO stg_guilherme.registrations VALUES (1, '2025-09-07', 'Completed', 1, 1);
INSERT INTO stg_guilherme.registrations VALUES (2, '2025-09-03', 'Completed', 3, 1);
INSERT INTO stg_guilherme.registrations VALUES (3, '2025-09-01', 'Completed', 5, 1);
INSERT INTO stg_guilherme.registrations VALUES (4, '2025-09-10', 'Completed', 7, 1);
INSERT INTO stg_guilherme.registrations VALUES (5, '2025-09-07', 'Completed', 9, 1);
INSERT INTO stg_guilherme.registrations VALUES (6, '2025-09-07', 'Completed', 11, 1);
INSERT INTO stg_guilherme.registrations VALUES (7, '2025-09-06', 'Completed', 13, 1);
INSERT INTO stg_guilherme.registrations VALUES (8, '2025-09-05', 'Completed', 2, 2);
INSERT INTO stg_guilherme.registrations VALUES (9, '2025-09-03', 'Completed', 4, 2);
INSERT INTO stg_guilherme.registrations VALUES (10, '2025-09-09', 'Completed', 6, 2);
INSERT INTO stg_guilherme.registrations VALUES (11, '2025-09-08', 'Completed', 8, 2);
INSERT INTO stg_guilherme.registrations VALUES (12, '2025-09-01', 'Completed', 10, 2);
INSERT INTO stg_guilherme.registrations VALUES (13, '2025-09-08', 'Completed', 12, 2);
INSERT INTO stg_guilherme.registrations VALUES (14, '2025-09-03', 'Completed', 14, 2);
INSERT INTO stg_guilherme.registrations VALUES (15, '2025-09-03', 'Dropped', 1, 3);
INSERT INTO stg_guilherme.registrations VALUES (16, '2025-09-10', 'Completed', 3, 3);
INSERT INTO stg_guilherme.registrations VALUES (17, '2025-09-11', 'Completed', 5, 3);
INSERT INTO stg_guilherme.registrations VALUES (18, '2025-09-08', 'Completed', 7, 3);
INSERT INTO stg_guilherme.registrations VALUES (19, '2025-09-02', 'Completed', 9, 3);
INSERT INTO stg_guilherme.registrations VALUES (20, '2025-09-01', 'Completed', 11, 3);
INSERT INTO stg_guilherme.registrations VALUES (21, '2025-09-03', 'Completed', 13, 3);
INSERT INTO stg_guilherme.registrations VALUES (22, '2025-09-09', 'Completed', 2, 4);
INSERT INTO stg_guilherme.registrations VALUES (23, '2025-09-03', 'Completed', 4, 4);
INSERT INTO stg_guilherme.registrations VALUES (24, '2025-09-03', 'Completed', 6, 4);
INSERT INTO stg_guilherme.registrations VALUES (25, '2025-09-06', 'Dropped', 8, 4);
INSERT INTO stg_guilherme.registrations VALUES (26, '2025-09-02', 'Completed', 10, 4);
INSERT INTO stg_guilherme.registrations VALUES (27, '2025-09-03', 'Completed', 12, 4);
INSERT INTO stg_guilherme.registrations VALUES (28, '2025-09-04', 'Completed', 14, 4);
INSERT INTO stg_guilherme.registrations VALUES (29, '2025-09-10', 'Completed', 15, 5);
INSERT INTO stg_guilherme.registrations VALUES (30, '2025-09-11', 'Completed', 18, 5);
INSERT INTO stg_guilherme.registrations VALUES (31, '2025-09-11', 'Completed', 21, 5);
INSERT INTO stg_guilherme.registrations VALUES (32, '2025-09-04', 'Completed', 24, 5);
INSERT INTO stg_guilherme.registrations VALUES (33, '2025-09-08', 'Completed', 27, 5);
INSERT INTO stg_guilherme.registrations VALUES (34, '2025-09-01', 'Completed', 30, 5);
INSERT INTO stg_guilherme.registrations VALUES (35, '2025-09-05', 'Completed', 16, 6);
INSERT INTO stg_guilherme.registrations VALUES (36, '2025-09-06', 'Completed', 19, 6);
INSERT INTO stg_guilherme.registrations VALUES (37, '2025-09-01', 'Completed', 22, 6);
INSERT INTO stg_guilherme.registrations VALUES (38, '2025-09-06', 'Completed', 25, 6);
INSERT INTO stg_guilherme.registrations VALUES (39, '2025-09-03', 'Completed', 28, 6);
INSERT INTO stg_guilherme.registrations VALUES (40, '2025-09-09', 'Completed', 31, 6);
INSERT INTO stg_guilherme.registrations VALUES (41, '2025-09-06', 'Completed', 17, 7);
INSERT INTO stg_guilherme.registrations VALUES (42, '2025-09-11', 'Completed', 20, 7);
INSERT INTO stg_guilherme.registrations VALUES (43, '2025-09-06', 'Completed', 23, 7);
INSERT INTO stg_guilherme.registrations VALUES (44, '2025-09-10', 'Completed', 26, 7);
INSERT INTO stg_guilherme.registrations VALUES (45, '2025-09-07', 'Completed', 29, 7);
INSERT INTO stg_guilherme.registrations VALUES (46, '2025-09-07', 'Completed', 32, 7);
INSERT INTO stg_guilherme.registrations VALUES (47, '2025-09-06', 'Dropped', 15, 8);
INSERT INTO stg_guilherme.registrations VALUES (48, '2025-09-05', 'Completed', 18, 8);
INSERT INTO stg_guilherme.registrations VALUES (49, '2025-09-03', 'Completed', 21, 8);
INSERT INTO stg_guilherme.registrations VALUES (50, '2025-09-06', 'Completed', 24, 8);
INSERT INTO stg_guilherme.registrations VALUES (51, '2025-09-10', 'Completed', 27, 8);
INSERT INTO stg_guilherme.registrations VALUES (52, '2025-09-09', 'Completed', 30, 8);
INSERT INTO stg_guilherme.registrations VALUES (53, '2025-09-08', 'Completed', 16, 9);
INSERT INTO stg_guilherme.registrations VALUES (54, '2025-09-05', 'Completed', 19, 9);
INSERT INTO stg_guilherme.registrations VALUES (55, '2025-09-08', 'Completed', 22, 9);
INSERT INTO stg_guilherme.registrations VALUES (56, '2025-09-02', 'Completed', 25, 9);
INSERT INTO stg_guilherme.registrations VALUES (57, '2025-09-08', 'Completed', 28, 9);
INSERT INTO stg_guilherme.registrations VALUES (58, '2025-09-05', 'Completed', 31, 9);
INSERT INTO stg_guilherme.registrations VALUES (59, '2025-09-03', 'Completed', 17, 10);
INSERT INTO stg_guilherme.registrations VALUES (60, '2025-09-10', 'Completed', 20, 10);
INSERT INTO stg_guilherme.registrations VALUES (61, '2025-09-03', 'Completed', 23, 10);
INSERT INTO stg_guilherme.registrations VALUES (62, '2025-09-05', 'Completed', 26, 10);
INSERT INTO stg_guilherme.registrations VALUES (63, '2025-09-08', 'Completed', 29, 10);
INSERT INTO stg_guilherme.registrations VALUES (64, '2025-09-05', 'Completed', 32, 10);
INSERT INTO stg_guilherme.registrations VALUES (65, '2026-01-06', 'Completed', 1, 11);
INSERT INTO stg_guilherme.registrations VALUES (66, '2026-01-06', 'Completed', 8, 11);
INSERT INTO stg_guilherme.registrations VALUES (67, '2026-01-11', 'Completed', 1, 12);
INSERT INTO stg_guilherme.registrations VALUES (68, '2026-01-11', 'Completed', 3, 12);
INSERT INTO stg_guilherme.registrations VALUES (69, '2026-01-15', 'Completed', 5, 12);
INSERT INTO stg_guilherme.registrations VALUES (70, '2026-01-12', 'Completed', 7, 12);
INSERT INTO stg_guilherme.registrations VALUES (71, '2026-01-12', 'Completed', 9, 12);
INSERT INTO stg_guilherme.registrations VALUES (72, '2026-01-08', 'Completed', 11, 12);
INSERT INTO stg_guilherme.registrations VALUES (73, '2026-01-12', 'Completed', 13, 12);
INSERT INTO stg_guilherme.registrations VALUES (74, '2026-01-08', 'Completed', 2, 13);
INSERT INTO stg_guilherme.registrations VALUES (75, '2026-01-06', 'Completed', 4, 13);
INSERT INTO stg_guilherme.registrations VALUES (76, '2026-01-14', 'Completed', 6, 13);
INSERT INTO stg_guilherme.registrations VALUES (77, '2026-01-12', 'Completed', 8, 13);
INSERT INTO stg_guilherme.registrations VALUES (78, '2026-01-11', 'Completed', 10, 13);
INSERT INTO stg_guilherme.registrations VALUES (79, '2026-01-13', 'Completed', 12, 13);
INSERT INTO stg_guilherme.registrations VALUES (80, '2026-01-11', 'Completed', 14, 13);
INSERT INTO stg_guilherme.registrations VALUES (81, '2026-01-08', 'Completed', 15, 14);
INSERT INTO stg_guilherme.registrations VALUES (82, '2026-01-08', 'Completed', 15, 15);
INSERT INTO stg_guilherme.registrations VALUES (83, '2026-01-10', 'Completed', 18, 15);
INSERT INTO stg_guilherme.registrations VALUES (84, '2026-01-08', 'Completed', 21, 15);
INSERT INTO stg_guilherme.registrations VALUES (85, '2026-01-13', 'Completed', 24, 15);
INSERT INTO stg_guilherme.registrations VALUES (86, '2026-01-11', 'Completed', 27, 15);
INSERT INTO stg_guilherme.registrations VALUES (87, '2026-01-06', 'Completed', 30, 15);
INSERT INTO stg_guilherme.registrations VALUES (88, '2026-01-09', 'Completed', 16, 16);
INSERT INTO stg_guilherme.registrations VALUES (89, '2026-01-05', 'Completed', 19, 16);
INSERT INTO stg_guilherme.registrations VALUES (90, '2026-01-13', 'Completed', 22, 16);
INSERT INTO stg_guilherme.registrations VALUES (91, '2026-01-08', 'Completed', 25, 16);
INSERT INTO stg_guilherme.registrations VALUES (92, '2026-01-06', 'Completed', 28, 16);
INSERT INTO stg_guilherme.registrations VALUES (93, '2026-01-11', 'Completed', 31, 16);
INSERT INTO stg_guilherme.registrations VALUES (94, '2026-01-05', 'Completed', 17, 17);
INSERT INTO stg_guilherme.registrations VALUES (95, '2026-01-05', 'Completed', 20, 17);
INSERT INTO stg_guilherme.registrations VALUES (96, '2026-01-13', 'Completed', 23, 17);
INSERT INTO stg_guilherme.registrations VALUES (97, '2026-01-11', 'Completed', 26, 17);
INSERT INTO stg_guilherme.registrations VALUES (98, '2026-01-14', 'Completed', 29, 17);
INSERT INTO stg_guilherme.registrations VALUES (99, '2026-01-15', 'Completed', 32, 17);
INSERT INTO stg_guilherme.registrations VALUES (100, '2026-09-10', 'Registered', 33, 18);
INSERT INTO stg_guilherme.registrations VALUES (101, '2026-09-04', 'Registered', 34, 18);
INSERT INTO stg_guilherme.registrations VALUES (102, '2026-09-05', 'Registered', 35, 18);
INSERT INTO stg_guilherme.registrations VALUES (103, '2026-09-07', 'Registered', 36, 18);
INSERT INTO stg_guilherme.registrations VALUES (104, '2026-09-08', 'Registered', 33, 19);
INSERT INTO stg_guilherme.registrations VALUES (105, '2026-09-04', 'Dropped', 34, 19);
INSERT INTO stg_guilherme.registrations VALUES (106, '2026-09-07', 'Registered', 35, 19);
INSERT INTO stg_guilherme.registrations VALUES (107, '2026-09-06', 'Registered', 36, 19);
INSERT INTO stg_guilherme.registrations VALUES (108, '2026-09-04', 'Registered', 7, 20);
INSERT INTO stg_guilherme.registrations VALUES (109, '2026-09-03', 'Registered', 9, 20);
INSERT INTO stg_guilherme.registrations VALUES (110, '2026-09-07', 'Registered', 11, 20);
INSERT INTO stg_guilherme.registrations VALUES (111, '2026-09-09', 'Registered', 13, 20);
INSERT INTO stg_guilherme.registrations VALUES (112, '2026-09-01', 'Registered', 8, 21);
INSERT INTO stg_guilherme.registrations VALUES (113, '2026-09-09', 'Registered', 10, 21);
INSERT INTO stg_guilherme.registrations VALUES (114, '2026-09-07', 'Registered', 12, 21);
INSERT INTO stg_guilherme.registrations VALUES (115, '2026-09-11', 'Registered', 14, 21);
INSERT INTO stg_guilherme.registrations VALUES (116, '2026-09-02', 'Registered', 7, 22);
INSERT INTO stg_guilherme.registrations VALUES (117, '2026-09-08', 'Registered', 9, 22);
INSERT INTO stg_guilherme.registrations VALUES (118, '2026-09-10', 'Registered', 11, 22);
INSERT INTO stg_guilherme.registrations VALUES (119, '2026-09-04', 'Registered', 13, 22);
INSERT INTO stg_guilherme.registrations VALUES (120, '2026-09-08', 'Registered', 8, 23);
INSERT INTO stg_guilherme.registrations VALUES (121, '2026-09-06', 'Registered', 10, 23);
INSERT INTO stg_guilherme.registrations VALUES (122, '2026-09-11', 'Registered', 12, 23);
INSERT INTO stg_guilherme.registrations VALUES (123, '2026-09-05', 'Registered', 14, 23);
INSERT INTO stg_guilherme.registrations VALUES (124, '2026-09-02', 'Registered', 7, 24);
INSERT INTO stg_guilherme.registrations VALUES (125, '2026-09-09', 'Registered', 9, 24);
INSERT INTO stg_guilherme.registrations VALUES (126, '2026-09-09', 'Registered', 11, 24);
INSERT INTO stg_guilherme.registrations VALUES (127, '2026-09-03', 'Registered', 13, 24);
INSERT INTO stg_guilherme.registrations VALUES (128, '2026-09-01', 'Registered', 8, 25);
INSERT INTO stg_guilherme.registrations VALUES (129, '2026-09-01', 'Registered', 10, 25);
INSERT INTO stg_guilherme.registrations VALUES (130, '2026-09-03', 'Registered', 12, 25);
INSERT INTO stg_guilherme.registrations VALUES (131, '2026-09-01', 'Registered', 14, 25);
INSERT INTO stg_guilherme.registrations VALUES (132, '2026-09-09', 'Registered', 37, 26);
INSERT INTO stg_guilherme.registrations VALUES (133, '2026-09-08', 'Registered', 38, 26);
INSERT INTO stg_guilherme.registrations VALUES (134, '2026-09-03', 'Registered', 39, 26);
INSERT INTO stg_guilherme.registrations VALUES (135, '2026-09-04', 'Registered', 40, 26);
INSERT INTO stg_guilherme.registrations VALUES (136, '2026-09-04', 'Registered', 37, 27);
INSERT INTO stg_guilherme.registrations VALUES (137, '2026-09-06', 'Registered', 38, 27);
INSERT INTO stg_guilherme.registrations VALUES (138, '2026-09-06', 'Registered', 39, 27);
INSERT INTO stg_guilherme.registrations VALUES (139, '2026-09-03', 'Registered', 40, 27);
INSERT INTO stg_guilherme.registrations VALUES (140, '2026-09-06', 'Registered', 21, 28);
INSERT INTO stg_guilherme.registrations VALUES (141, '2026-09-02', 'Registered', 22, 28);
INSERT INTO stg_guilherme.registrations VALUES (142, '2026-09-04', 'Registered', 23, 28);
INSERT INTO stg_guilherme.registrations VALUES (143, '2026-09-08', 'Registered', 24, 28);
INSERT INTO stg_guilherme.registrations VALUES (144, '2026-09-08', 'Registered', 25, 28);
INSERT INTO stg_guilherme.registrations VALUES (145, '2026-09-10', 'Registered', 26, 28);
INSERT INTO stg_guilherme.registrations VALUES (146, '2026-09-01', 'Registered', 21, 29);
INSERT INTO stg_guilherme.registrations VALUES (147, '2026-09-05', 'Registered', 22, 29);
INSERT INTO stg_guilherme.registrations VALUES (148, '2026-09-05', 'Registered', 23, 29);
INSERT INTO stg_guilherme.registrations VALUES (149, '2026-09-04', 'Registered', 24, 29);
INSERT INTO stg_guilherme.registrations VALUES (150, '2026-09-06', 'Registered', 25, 29);
INSERT INTO stg_guilherme.registrations VALUES (151, '2026-09-02', 'Registered', 26, 29);
INSERT INTO stg_guilherme.registrations VALUES (152, '2026-09-11', 'Registered', 21, 30);
INSERT INTO stg_guilherme.registrations VALUES (153, '2026-09-03', 'Registered', 22, 30);
INSERT INTO stg_guilherme.registrations VALUES (154, '2026-09-11', 'Registered', 23, 30);
INSERT INTO stg_guilherme.registrations VALUES (155, '2026-09-11', 'Registered', 24, 30);
INSERT INTO stg_guilherme.registrations VALUES (156, '2026-09-10', 'Registered', 25, 30);
INSERT INTO stg_guilherme.registrations VALUES (157, '2026-09-03', 'Registered', 26, 30);
INSERT INTO stg_guilherme.registrations VALUES (158, '2026-09-03', 'Registered', 27, 31);
INSERT INTO stg_guilherme.registrations VALUES (159, '2026-09-11', 'Registered', 28, 31);
INSERT INTO stg_guilherme.registrations VALUES (160, '2026-09-02', 'Registered', 29, 31);
INSERT INTO stg_guilherme.registrations VALUES (161, '2026-09-03', 'Registered', 30, 31);
INSERT INTO stg_guilherme.registrations VALUES (162, '2026-09-02', 'Registered', 31, 31);
INSERT INTO stg_guilherme.registrations VALUES (163, '2026-09-10', 'Registered', 32, 31);
INSERT INTO stg_guilherme.registrations VALUES (164, '2026-09-06', 'Registered', 27, 32);
INSERT INTO stg_guilherme.registrations VALUES (165, '2026-09-02', 'Registered', 28, 32);
INSERT INTO stg_guilherme.registrations VALUES (166, '2026-09-01', 'Registered', 29, 32);
INSERT INTO stg_guilherme.registrations VALUES (167, '2026-09-08', 'Registered', 30, 32);
INSERT INTO stg_guilherme.registrations VALUES (168, '2026-09-03', 'Registered', 31, 32);
INSERT INTO stg_guilherme.registrations VALUES (169, '2026-09-05', 'Registered', 32, 32);
INSERT INTO stg_guilherme.registrations VALUES (170, '2026-09-07', 'Registered', 27, 33);
INSERT INTO stg_guilherme.registrations VALUES (171, '2026-09-04', 'Registered', 28, 33);
INSERT INTO stg_guilherme.registrations VALUES (172, '2026-09-09', 'Registered', 29, 33);
INSERT INTO stg_guilherme.registrations VALUES (173, '2026-09-03', 'Registered', 30, 33);
INSERT INTO stg_guilherme.registrations VALUES (174, '2026-09-04', 'Registered', 31, 33);
INSERT INTO stg_guilherme.registrations VALUES (175, '2026-09-09', 'Registered', 32, 33);

-- grades: 96 rows
INSERT INTO stg_guilherme.grades VALUES (1, 80.00, '2026-01-08', 1);
INSERT INTO stg_guilherme.grades VALUES (2, 81.25, '2025-12-30', 2);
INSERT INTO stg_guilherme.grades VALUES (3, 38.50, '2026-01-07', 3);
INSERT INTO stg_guilherme.grades VALUES (4, 72.50, '2026-01-01', 4);
INSERT INTO stg_guilherme.grades VALUES (5, 55.25, '2026-01-08', 5);
INSERT INTO stg_guilherme.grades VALUES (6, 57.50, '2026-01-07', 6);
INSERT INTO stg_guilherme.grades VALUES (7, 85.75, '2025-12-26', 7);
INSERT INTO stg_guilherme.grades VALUES (8, 86.50, '2026-01-02', 8);
INSERT INTO stg_guilherme.grades VALUES (9, 66.25, '2025-12-28', 9);
INSERT INTO stg_guilherme.grades VALUES (10, 70.50, '2026-01-01', 10);
INSERT INTO stg_guilherme.grades VALUES (11, 80.25, '2025-12-31', 11);
INSERT INTO stg_guilherme.grades VALUES (12, 71.75, '2025-12-27', 12);
INSERT INTO stg_guilherme.grades VALUES (13, 65.25, '2026-01-07', 13);
INSERT INTO stg_guilherme.grades VALUES (14, 96.25, '2026-01-06', 14);
INSERT INTO stg_guilherme.grades VALUES (15, 70.25, '2026-01-02', 16);
INSERT INTO stg_guilherme.grades VALUES (16, 81.00, '2026-01-02', 17);
INSERT INTO stg_guilherme.grades VALUES (17, 67.50, '2025-12-27', 18);
INSERT INTO stg_guilherme.grades VALUES (18, 75.00, '2025-12-28', 19);
INSERT INTO stg_guilherme.grades VALUES (19, 67.25, '2026-01-04', 20);
INSERT INTO stg_guilherme.grades VALUES (20, 65.00, '2025-12-31', 21);
INSERT INTO stg_guilherme.grades VALUES (21, 90.75, '2025-12-26', 22);
INSERT INTO stg_guilherme.grades VALUES (22, 67.75, '2026-01-01', 23);
INSERT INTO stg_guilherme.grades VALUES (23, 85.50, '2026-01-03', 24);
INSERT INTO stg_guilherme.grades VALUES (24, 88.00, '2026-01-04', 26);
INSERT INTO stg_guilherme.grades VALUES (25, 35.75, '2025-12-26', 27);
INSERT INTO stg_guilherme.grades VALUES (26, 76.25, '2026-01-02', 28);
INSERT INTO stg_guilherme.grades VALUES (27, 81.50, '2025-12-29', 29);
INSERT INTO stg_guilherme.grades VALUES (28, 34.50, '2025-12-30', 30);
INSERT INTO stg_guilherme.grades VALUES (29, 96.00, '2025-12-29', 31);
INSERT INTO stg_guilherme.grades VALUES (30, 70.75, '2026-01-05', 32);
INSERT INTO stg_guilherme.grades VALUES (31, 88.75, '2025-12-26', 33);
INSERT INTO stg_guilherme.grades VALUES (32, 63.50, '2025-12-29', 34);
INSERT INTO stg_guilherme.grades VALUES (33, 86.50, '2026-01-02', 35);
INSERT INTO stg_guilherme.grades VALUES (34, 31.75, '2025-12-31', 36);
INSERT INTO stg_guilherme.grades VALUES (35, 38.25, '2025-12-28', 37);
INSERT INTO stg_guilherme.grades VALUES (36, 73.00, '2026-01-05', 38);
INSERT INTO stg_guilherme.grades VALUES (37, 65.50, '2026-01-02', 39);
INSERT INTO stg_guilherme.grades VALUES (38, 36.00, '2026-01-08', 40);
INSERT INTO stg_guilherme.grades VALUES (39, 80.00, '2026-01-08', 41);
INSERT INTO stg_guilherme.grades VALUES (40, 68.75, '2025-12-27', 42);
INSERT INTO stg_guilherme.grades VALUES (41, 83.25, '2026-01-04', 43);
INSERT INTO stg_guilherme.grades VALUES (42, 95.25, '2025-12-27', 44);
INSERT INTO stg_guilherme.grades VALUES (43, 77.50, '2026-01-05', 45);
INSERT INTO stg_guilherme.grades VALUES (44, 67.00, '2026-01-06', 46);
INSERT INTO stg_guilherme.grades VALUES (45, 77.75, '2026-01-02', 48);
INSERT INTO stg_guilherme.grades VALUES (46, 60.00, '2026-01-08', 49);
INSERT INTO stg_guilherme.grades VALUES (47, 82.25, '2025-12-29', 50);
INSERT INTO stg_guilherme.grades VALUES (48, 62.75, '2025-12-29', 51);
INSERT INTO stg_guilherme.grades VALUES (49, 80.50, '2026-01-01', 52);
INSERT INTO stg_guilherme.grades VALUES (50, 39.00, '2026-01-03', 53);
INSERT INTO stg_guilherme.grades VALUES (51, 33.25, '2026-01-03', 54);
INSERT INTO stg_guilherme.grades VALUES (52, 84.25, '2026-01-02', 55);
INSERT INTO stg_guilherme.grades VALUES (53, 52.25, '2025-12-28', 56);
INSERT INTO stg_guilherme.grades VALUES (54, 70.50, '2025-12-26', 57);
INSERT INTO stg_guilherme.grades VALUES (55, 65.50, '2025-12-29', 58);
INSERT INTO stg_guilherme.grades VALUES (56, 77.25, '2025-12-31', 59);
INSERT INTO stg_guilherme.grades VALUES (57, 84.50, '2025-12-27', 60);
INSERT INTO stg_guilherme.grades VALUES (58, 81.75, '2025-12-27', 61);
INSERT INTO stg_guilherme.grades VALUES (59, 62.75, '2025-12-27', 62);
INSERT INTO stg_guilherme.grades VALUES (60, 74.50, '2026-01-01', 63);
INSERT INTO stg_guilherme.grades VALUES (61, 72.50, '2026-01-03', 64);
INSERT INTO stg_guilherme.grades VALUES (62, 74.25, '2026-06-03', 65);
INSERT INTO stg_guilherme.grades VALUES (63, 70.50, '2026-06-11', 66);
INSERT INTO stg_guilherme.grades VALUES (64, 78.75, '2026-06-10', 67);
INSERT INTO stg_guilherme.grades VALUES (65, 66.25, '2026-06-05', 68);
INSERT INTO stg_guilherme.grades VALUES (66, 74.25, '2026-06-02', 69);
INSERT INTO stg_guilherme.grades VALUES (67, 67.75, '2026-06-05', 70);
INSERT INTO stg_guilherme.grades VALUES (68, 32.50, '2026-06-05', 71);
INSERT INTO stg_guilherme.grades VALUES (69, 73.00, '2026-06-09', 72);
INSERT INTO stg_guilherme.grades VALUES (70, 67.00, '2026-06-08', 73);
INSERT INTO stg_guilherme.grades VALUES (71, 95.25, '2026-06-08', 74);
INSERT INTO stg_guilherme.grades VALUES (72, 84.50, '2026-06-07', 75);
INSERT INTO stg_guilherme.grades VALUES (73, 69.00, '2026-06-03', 76);
INSERT INTO stg_guilherme.grades VALUES (74, 36.75, '2026-06-10', 77);
INSERT INTO stg_guilherme.grades VALUES (75, 59.75, '2026-06-11', 78);
INSERT INTO stg_guilherme.grades VALUES (76, 74.50, '2026-06-04', 79);
INSERT INTO stg_guilherme.grades VALUES (77, 87.75, '2026-05-30', 80);
INSERT INTO stg_guilherme.grades VALUES (78, 68.50, '2026-05-29', 81);
INSERT INTO stg_guilherme.grades VALUES (79, 69.50, '2026-06-06', 82);
INSERT INTO stg_guilherme.grades VALUES (80, 37.50, '2026-06-09', 83);
INSERT INTO stg_guilherme.grades VALUES (81, 79.50, '2026-06-03', 84);
INSERT INTO stg_guilherme.grades VALUES (82, 84.25, '2026-06-09', 85);
INSERT INTO stg_guilherme.grades VALUES (83, 69.75, '2026-06-10', 86);
INSERT INTO stg_guilherme.grades VALUES (84, 61.00, '2026-06-04', 87);
INSERT INTO stg_guilherme.grades VALUES (85, 52.00, '2026-05-30', 88);
INSERT INTO stg_guilherme.grades VALUES (86, 71.25, '2026-06-03', 89);
INSERT INTO stg_guilherme.grades VALUES (87, 69.25, '2026-05-31', 90);
INSERT INTO stg_guilherme.grades VALUES (88, 75.00, '2026-06-01', 91);
INSERT INTO stg_guilherme.grades VALUES (89, 61.00, '2026-05-31', 92);
INSERT INTO stg_guilherme.grades VALUES (90, 67.50, '2026-06-09', 93);
INSERT INTO stg_guilherme.grades VALUES (91, 79.00, '2026-06-02', 94);
INSERT INTO stg_guilherme.grades VALUES (92, 29.50, '2026-06-09', 95);
INSERT INTO stg_guilherme.grades VALUES (93, 74.00, '2026-05-31', 96);
INSERT INTO stg_guilherme.grades VALUES (94, 64.50, '2026-06-02', 97);
INSERT INTO stg_guilherme.grades VALUES (95, 66.00, '2026-05-29', 98);
INSERT INTO stg_guilherme.grades VALUES (96, 64.75, '2026-05-31', 99);

-- 3. Primary keys and unique constraints (added after the data) -----

ALTER TABLE ONLY stg_guilherme.class_groups
    ADD CONSTRAINT class_groups_pkey PRIMARY KEY (group_id);

ALTER TABLE ONLY stg_guilherme.course_prerequisites
    ADD CONSTRAINT course_prerequisites_pkey PRIMARY KEY (course_id, prerequisite_course_id);

ALTER TABLE ONLY stg_guilherme.courses
    ADD CONSTRAINT courses_course_code_key UNIQUE (course_code);

ALTER TABLE ONLY stg_guilherme.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (course_id);

ALTER TABLE ONLY stg_guilherme.departments
    ADD CONSTRAINT departments_department_name_key UNIQUE (department_name);

ALTER TABLE ONLY stg_guilherme.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);

ALTER TABLE ONLY stg_guilherme.grades
    ADD CONSTRAINT grades_pkey PRIMARY KEY (grade_id);

ALTER TABLE ONLY stg_guilherme.grades
    ADD CONSTRAINT grades_registration_id_key UNIQUE (registration_id);

ALTER TABLE ONLY stg_guilherme.modules
    ADD CONSTRAINT modules_module_code_key UNIQUE (module_code);

ALTER TABLE ONLY stg_guilherme.modules
    ADD CONSTRAINT modules_pkey PRIMARY KEY (module_id);

ALTER TABLE ONLY stg_guilherme.professors
    ADD CONSTRAINT professors_email_key UNIQUE (email);

ALTER TABLE ONLY stg_guilherme.professors
    ADD CONSTRAINT professors_pkey PRIMARY KEY (professor_id);

ALTER TABLE ONLY stg_guilherme.registration_periods
    ADD CONSTRAINT registration_periods_pkey PRIMARY KEY (period_id);

ALTER TABLE ONLY stg_guilherme.registrations
    ADD CONSTRAINT registrations_pkey PRIMARY KEY (registration_id);

ALTER TABLE ONLY stg_guilherme.students
    ADD CONSTRAINT students_email_key UNIQUE (email);

ALTER TABLE ONLY stg_guilherme.students
    ADD CONSTRAINT students_pkey PRIMARY KEY (student_id);

ALTER TABLE ONLY stg_guilherme.registrations
    ADD CONSTRAINT uq_registrations_student_group UNIQUE (student_id, group_id);

COMMIT;
