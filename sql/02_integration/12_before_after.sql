-- =====================================================================
-- University Campus Alliance - BEFORE vs AFTER the shared data dictionary
-- Owner: Carolina
-- Run after 10_integration.sql. Good screenshots for the integration slide.
-- =====================================================================

-- 1. BEFORE (structure): how each member stored the SAME information
-- Business question: how different were our 7 databases?
-- One line per member: the enrolment table and its columns as they came in.
SELECT c.table_schema AS member_schema,
       c.table_name   AS enrolment_table,
       string_agg(c.column_name || ' ' || c.data_type, ', ' ORDER BY c.ordinal_position) AS columns_before
FROM information_schema.columns c
WHERE (c.table_schema, c.table_name) IN (
        ('stg_guilherme', 'registrations'),
        ('stg_roberto',   'registration'),
        ('stg_carolina',  'registration'),
        ('stg_stephanie', 'student_group_registrations'),
        ('stg_mile',      'student_group_registrations'),
        ('stg_rogelio',   'registrations'),
        ('stg_oscar',     'enrollments'))
GROUP BY c.table_schema, c.table_name
ORDER BY c.table_schema;

-- 2. BEFORE (student table): names of the same fields in each member
SELECT c.table_schema AS member_schema,
       c.table_name   AS student_table,
       string_agg(c.column_name, ', ' ORDER BY c.ordinal_position) AS columns_before
FROM information_schema.columns c
WHERE c.table_schema LIKE 'stg\_%'
  AND c.table_name IN ('student', 'students')
GROUP BY c.table_schema, c.table_name
ORDER BY c.table_schema;

-- 3. AFTER (structure): the ONE shared model every member now follows
SELECT column_name || ' ' || data_type AS column_after
FROM information_schema.columns
WHERE table_schema = 'integration' AND table_name = 'v_enrolment'
ORDER BY ordinal_position;

-- 4. BEFORE vs AFTER (values): every source term and status label and
--    the standard value it became
-- Business question: how were the term and status clashes resolved?
SELECT e.university_code,
       s.source_term      AS term_before,
       e.term_code        AS term_after,
       COALESCE(s.source_status, '(no status column)') AS status_before,
       e.enrolment_status AS status_after,
       COUNT(*)           AS enrolments
FROM integration.v_enrolment_source s
JOIN integration.v_enrolment e USING (university_code, source_enrolment_id)
GROUP BY e.university_code, s.source_term, e.term_code, s.source_status, e.enrolment_status
ORDER BY e.university_code, e.term_code, status_after;

-- 5. BEFORE vs AFTER (one real row per member, side by side)
SELECT DISTINCT ON (e.university_code)
       e.university_code,
       e.source_enrolment_id,
       s.source_term     AS term_before,
       e.term_code       AS term_after,
       COALESCE(s.source_status, '(no status column)') AS status_before,
       e.enrolment_status AS status_after,
       s.grade_value     AS grade_before,
       e.grade_value     AS grade_after,
       COALESCE(e.dq_issue, 'Valid') AS quality
FROM integration.v_enrolment e
JOIN integration.v_enrolment_source s USING (university_code, source_enrolment_id)
ORDER BY e.university_code, e.source_enrolment_id;
