-- =====================================================================
-- University Campus Alliance - PARTITIONING DEMO (Part 5: Recommend)
-- Owner: Oscar
-- Run after: 03_warehouse/21_etl.sql
--
-- Business question: if the alliance grows (more members, more years),
-- how do we split the fact table so each query reads only the data it needs?
--
-- Partitioning = ONE server, the table is split into pieces (partitions).
-- Sharding     = the same idea across SEVERAL servers (each shard on its own node).
-- The partition key we choose here (university) is the shard key we would
-- use later. This demo proves the idea on our real data.
-- =====================================================================

BEGIN;

DROP TABLE IF EXISTS dw.fact_enrolment_partitioned CASCADE;

-- 1. Same columns as dw.fact_enrolment, split by university (LIST partitioning)
CREATE TABLE dw.fact_enrolment_partitioned (
    LIKE dw.fact_enrolment INCLUDING DEFAULTS
) PARTITION BY LIST (university_key);

-- 2. One partition per member university (named after its code)
DO $$
DECLARE u RECORD;
BEGIN
    FOR u IN SELECT university_key, LOWER(university_code) AS code FROM dw.dim_university LOOP
        EXECUTE format(
            'CREATE TABLE dw.fact_enrolment_p_%s PARTITION OF dw.fact_enrolment_partitioned
             FOR VALUES IN (%s)', u.code, u.university_key);
    END LOOP;
END $$;

-- 3. Load the same rows as the real fact table
INSERT INTO dw.fact_enrolment_partitioned
SELECT * FROM dw.fact_enrolment;

COMMIT;

-- 4. Rows per partition: this is how the data would be spread across shards
SELECT tableoid::regclass AS partition, COUNT(*) AS rows
FROM dw.fact_enrolment_partitioned
GROUP BY tableoid
ORDER BY rows DESC;

-- 5. PARTITION PRUNING: a query for one university reads ONE partition only
-- 5a. Key known when planning: only fact_enrolment_p_car appears in the plan
--     (university_key 1 = CAR, keys follow the alphabetical order of the codes)
EXPLAIN (COSTS OFF)
SELECT AVG(grade_value)
FROM dw.fact_enrolment_partitioned
WHERE university_key = 1;

-- 5b. Key found at run time (by code): every other partition shows "(never executed)"
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT AVG(grade_value)
FROM dw.fact_enrolment_partitioned
WHERE university_key = (SELECT university_key FROM dw.dim_university WHERE university_code = 'GUI');

-- 6. The skew problem: partitions are very uneven (one member holds over half
--    of all rows). On separate servers, that node would become a "hot shard".
SELECT u.university_code,
       COUNT(*) AS rows,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_alliance
FROM dw.fact_enrolment_partitioned f
JOIN dw.dim_university u USING (university_key)
GROUP BY u.university_code
ORDER BY rows DESC;

-- Clean-up (optional): DROP TABLE dw.fact_enrolment_partitioned CASCADE;
