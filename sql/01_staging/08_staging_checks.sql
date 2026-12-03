-- =====================================================================
-- University Campus Alliance - STAGING CHECKS
-- Owner: Guilherme
-- Business question: did every row in the members' backups arrive
-- in staging? Expected = INSERT lines counted in each backup file.
-- Every line must show status = 'OK'.
-- =====================================================================

WITH expected(member, table_name, expected_rows) AS (
    VALUES
        ('guilherme', 'departments', 3),
        ('guilherme', 'courses', 5),
        ('guilherme', 'course_prerequisites', 3),
        ('guilherme', 'modules', 15),
        ('guilherme', 'professors', 8),
        ('guilherme', 'students', 40),
        ('guilherme', 'registration_periods', 3),
        ('guilherme', 'class_groups', 33),
        ('guilherme', 'registrations', 175),
        ('guilherme', 'grades', 96),
        ('roberto', 'department', 4),
        ('roberto', 'course', 7),
        ('roberto', 'prerequisite', 4),
        ('roberto', 'module', 9),
        ('roberto', 'professor', 6),
        ('roberto', 'student', 12),
        ('roberto', 'class_group', 11),
        ('roberto', 'registration', 33),
        ('carolina', 'department', 3),
        ('carolina', 'subject', 6),
        ('carolina', 'prerequisites', 3),
        ('carolina', 'modules', 8),
        ('carolina', 'teacher', 4),
        ('carolina', 'student', 11),
        ('carolina', 'group_class', 6),
        ('carolina', 'registration', 27),
        ('stephanie', 'departments', 3),
        ('stephanie', 'courses', 5),
        ('stephanie', 'course_prerequisites', 3),
        ('stephanie', 'modules', 6),
        ('stephanie', 'professors', 5),
        ('stephanie', 'students', 6),
        ('stephanie', 'class_groups', 6),
        ('stephanie', 'student_group_registrations', 6),
        ('stephanie', 'grades', 6),
        ('mile', 'departments', 3),
        ('mile', 'courses', 6),
        ('mile', 'periods', 12),
        ('mile', 'modules', 48),
        ('mile', 'module_prerequisites', 24),
        ('mile', 'professors', 5),
        ('mile', 'students', 20),
        ('mile', 'class_groups', 48),
        ('mile', 'student_group_registrations', 40),
        ('rogelio', 'departments', 3),
        ('rogelio', 'courses', 5),
        ('rogelio', 'course_prerequisites', 3),
        ('rogelio', 'modules', 7),
        ('rogelio', 'professors', 4),
        ('rogelio', 'students', 10),
        ('rogelio', 'class_groups', 8),
        ('rogelio', 'registrations', 23),
        ('oscar', 'departments', 3),
        ('oscar', 'courses', 3),
        ('oscar', 'prerequisites', 3),
        ('oscar', 'modules', 3),
        ('oscar', 'professors', 3),
        ('oscar', 'students', 12),
        ('oscar', 'registration_period', 3),
        ('oscar', 'groups', 5),
        ('oscar', 'enrollments', 22)
),
loaded(member, table_name, loaded_rows) AS (
    SELECT 'guilherme', 'departments', COUNT(*) FROM stg_guilherme.departments
    UNION ALL SELECT 'guilherme', 'courses', COUNT(*) FROM stg_guilherme.courses
    UNION ALL SELECT 'guilherme', 'course_prerequisites', COUNT(*) FROM stg_guilherme.course_prerequisites
    UNION ALL SELECT 'guilherme', 'modules', COUNT(*) FROM stg_guilherme.modules
    UNION ALL SELECT 'guilherme', 'professors', COUNT(*) FROM stg_guilherme.professors
    UNION ALL SELECT 'guilherme', 'students', COUNT(*) FROM stg_guilherme.students
    UNION ALL SELECT 'guilherme', 'registration_periods', COUNT(*) FROM stg_guilherme.registration_periods
    UNION ALL SELECT 'guilherme', 'class_groups', COUNT(*) FROM stg_guilherme.class_groups
    UNION ALL SELECT 'guilherme', 'registrations', COUNT(*) FROM stg_guilherme.registrations
    UNION ALL SELECT 'guilherme', 'grades', COUNT(*) FROM stg_guilherme.grades
    UNION ALL SELECT 'roberto', 'department', COUNT(*) FROM stg_roberto.department
    UNION ALL SELECT 'roberto', 'course', COUNT(*) FROM stg_roberto.course
    UNION ALL SELECT 'roberto', 'prerequisite', COUNT(*) FROM stg_roberto.prerequisite
    UNION ALL SELECT 'roberto', 'module', COUNT(*) FROM stg_roberto.module
    UNION ALL SELECT 'roberto', 'professor', COUNT(*) FROM stg_roberto.professor
    UNION ALL SELECT 'roberto', 'student', COUNT(*) FROM stg_roberto.student
    UNION ALL SELECT 'roberto', 'class_group', COUNT(*) FROM stg_roberto.class_group
    UNION ALL SELECT 'roberto', 'registration', COUNT(*) FROM stg_roberto.registration
    UNION ALL SELECT 'carolina', 'department', COUNT(*) FROM stg_carolina.department
    UNION ALL SELECT 'carolina', 'subject', COUNT(*) FROM stg_carolina.subject
    UNION ALL SELECT 'carolina', 'prerequisites', COUNT(*) FROM stg_carolina.prerequisites
    UNION ALL SELECT 'carolina', 'modules', COUNT(*) FROM stg_carolina.modules
    UNION ALL SELECT 'carolina', 'teacher', COUNT(*) FROM stg_carolina.teacher
    UNION ALL SELECT 'carolina', 'student', COUNT(*) FROM stg_carolina.student
    UNION ALL SELECT 'carolina', 'group_class', COUNT(*) FROM stg_carolina.group_class
    UNION ALL SELECT 'carolina', 'registration', COUNT(*) FROM stg_carolina.registration
    UNION ALL SELECT 'stephanie', 'departments', COUNT(*) FROM stg_stephanie.departments
    UNION ALL SELECT 'stephanie', 'courses', COUNT(*) FROM stg_stephanie.courses
    UNION ALL SELECT 'stephanie', 'course_prerequisites', COUNT(*) FROM stg_stephanie.course_prerequisites
    UNION ALL SELECT 'stephanie', 'modules', COUNT(*) FROM stg_stephanie.modules
    UNION ALL SELECT 'stephanie', 'professors', COUNT(*) FROM stg_stephanie.professors
    UNION ALL SELECT 'stephanie', 'students', COUNT(*) FROM stg_stephanie.students
    UNION ALL SELECT 'stephanie', 'class_groups', COUNT(*) FROM stg_stephanie.class_groups
    UNION ALL SELECT 'stephanie', 'student_group_registrations', COUNT(*) FROM stg_stephanie.student_group_registrations
    UNION ALL SELECT 'stephanie', 'grades', COUNT(*) FROM stg_stephanie.grades
    UNION ALL SELECT 'mile', 'departments', COUNT(*) FROM stg_mile.departments
    UNION ALL SELECT 'mile', 'courses', COUNT(*) FROM stg_mile.courses
    UNION ALL SELECT 'mile', 'periods', COUNT(*) FROM stg_mile.periods
    UNION ALL SELECT 'mile', 'modules', COUNT(*) FROM stg_mile.modules
    UNION ALL SELECT 'mile', 'module_prerequisites', COUNT(*) FROM stg_mile.module_prerequisites
    UNION ALL SELECT 'mile', 'professors', COUNT(*) FROM stg_mile.professors
    UNION ALL SELECT 'mile', 'students', COUNT(*) FROM stg_mile.students
    UNION ALL SELECT 'mile', 'class_groups', COUNT(*) FROM stg_mile.class_groups
    UNION ALL SELECT 'mile', 'student_group_registrations', COUNT(*) FROM stg_mile.student_group_registrations
    UNION ALL SELECT 'rogelio', 'departments', COUNT(*) FROM stg_rogelio.departments
    UNION ALL SELECT 'rogelio', 'courses', COUNT(*) FROM stg_rogelio.courses
    UNION ALL SELECT 'rogelio', 'course_prerequisites', COUNT(*) FROM stg_rogelio.course_prerequisites
    UNION ALL SELECT 'rogelio', 'modules', COUNT(*) FROM stg_rogelio.modules
    UNION ALL SELECT 'rogelio', 'professors', COUNT(*) FROM stg_rogelio.professors
    UNION ALL SELECT 'rogelio', 'students', COUNT(*) FROM stg_rogelio.students
    UNION ALL SELECT 'rogelio', 'class_groups', COUNT(*) FROM stg_rogelio.class_groups
    UNION ALL SELECT 'rogelio', 'registrations', COUNT(*) FROM stg_rogelio.registrations
    UNION ALL SELECT 'oscar', 'departments', COUNT(*) FROM stg_oscar.departments
    UNION ALL SELECT 'oscar', 'courses', COUNT(*) FROM stg_oscar.courses
    UNION ALL SELECT 'oscar', 'prerequisites', COUNT(*) FROM stg_oscar.prerequisites
    UNION ALL SELECT 'oscar', 'modules', COUNT(*) FROM stg_oscar.modules
    UNION ALL SELECT 'oscar', 'professors', COUNT(*) FROM stg_oscar.professors
    UNION ALL SELECT 'oscar', 'students', COUNT(*) FROM stg_oscar.students
    UNION ALL SELECT 'oscar', 'registration_period', COUNT(*) FROM stg_oscar.registration_period
    UNION ALL SELECT 'oscar', 'groups', COUNT(*) FROM stg_oscar.groups
    UNION ALL SELECT 'oscar', 'enrollments', COUNT(*) FROM stg_oscar.enrollments
)
SELECT e.member,
       e.table_name,
       e.expected_rows,
       l.loaded_rows,
       CASE WHEN e.expected_rows = l.loaded_rows THEN 'OK' ELSE 'CHECK' END AS status
FROM expected e
JOIN loaded  l USING (member, table_name)
ORDER BY e.member, e.table_name;

-- Summary: one line per member (students, registrations and tables loaded)
SELECT schema_name AS staging_schema,
       (SELECT COUNT(*) FROM information_schema.tables t
         WHERE t.table_schema = s.schema_name) AS tables_loaded
FROM information_schema.schemata s
WHERE schema_name LIKE 'stg\_%'
ORDER BY schema_name;
