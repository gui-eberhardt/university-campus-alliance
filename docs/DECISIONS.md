# Design decisions

Why the alliance warehouse is built the way it is. Each decision lists what was chosen and the reason behind it.
Numbers come from the scripts in `sql/` run on the fictional data in `data/source/`.

## 1. Staging: one schema per member

| Decision | Why |
|---|---|
| One PostgreSQL database (`alliance_db`) with one schema per member (`stg_guilherme` … `stg_oscar`) | PostgreSQL cannot join tables across databases without `dblink` or `postgres_fdw`. Schemas keep each member's tables apart (several members have a table called `students`) while still allowing one SQL query over all seven. |
| Staging is a **raw copy**: tables, data, primary keys and unique keys only | Triggers, functions, foreign keys, grants and owners belong to each member's operational (OLTP) system. Copying them would make the load fragile and would fire business rules that have nothing to do with analysis. |
| Operational tables left out on purpose (grade audit log, gym tables, 200,000 attendance rows) | Only tables needed to answer the question are copied. This keeps the landing zone small and follows data minimisation. |
| Every staging script is idempotent (`DROP SCHEMA … CASCADE`, then rebuild, in one transaction) | Any member can reload their data at any time without leaving half-loaded tables behind. |
| Row counts checked against the source for every table (`08_staging_checks.sql`) | The first proof that nothing was lost: 61 of 61 tables match the member exports. |
| Transformations happen inside the database, after loading | Strictly the pipeline is ELT: raw data lands first and SQL does the transformation, so every step can be re-run and inspected. |

## 2. Integration: resolving the conflicts between seven designs

| Conflict | Example | Resolution |
|---|---|---|
| **Same-looking labels with different meanings** (semantic heterogeneity) | Roberto's `2025-S2` is Spring 2026, but Carolina's `2025-2` is Autumn 2025 | `integration.term_map` translates each member's label into one academic year and semester, with a generated `term_code` (`2025-26 S1`). 20 labels became 8 terms. A row with an unmapped term is rejected, not guessed. |
| **Synonyms** (structural heterogeneity) | `teacher` / `professor`, `subject` / `course`, `registration` / `enrolment` | A shared data dictionary (`integration.data_dictionary`, 23 attributes) and a mapping table (`integration.source_mapping`, 49 rows: 7 entities × 7 members). |
| **Different status vocabularies** | `Registered`, `active`, `Active`, `completed`, `cancelled`, no status at all | `integration.status_map` maps 11 labels to 3 (`Enrolled`, `Completed`, `Withdrawn`). Where a member has no status, the rule is: graded means `Completed`, otherwise `Enrolled`. |
| **Keys that are only unique inside one member** | Every member has a student 1 | Every id is always paired with a `university_code` (GUI, ROB, CAR, STE, MIL, ROG, OSC). Oscar's composite key (student + group) becomes one source enrolment id. |
| **Test data** | Student 999 at one member, students 11 and 12 at another | Listed in `integration.excluded_students` and kept out of the warehouse. |
| **Invalid values** | A grade of 150 | Rejected to `dw.etl_rejects` with the reason; a `CHECK` constraint on the fact table blocks it as well. |
| **Departments named differently** | 21 department names across members | `analysis.subject_area_map` groups them into 5 subject areas (a conformed dimension), so Business at one member can be compared with Business at another. |

The integration layer is made of **views**, not copies: `v_student`, `v_enrolment_source` and `v_enrolment` always reflect the current staging data and flag problem rows in a `dq_issue` column instead of silently dropping them.

## 3. Warehouse: star schema

| Decision | Why |
|---|---|
| Grain: **one student in one module in one term** (`fact_enrolment`, 324 rows) | Grades and pass rates exist at enrolment level. Starting at the lowest grain lets the same table roll up to module, subject area, university or term. |
| Four dimensions: `dim_university`, `dim_term`, `dim_module`, `dim_student` | University to compare members, term for change over time, module (with course and department) for subject areas, student for the risk signals. |
| **Star, not snowflake**: `dim_module` holds course and department columns | Fewer joins for Tableau and for analysts. The duplication is acceptable in a read-only warehouse. |
| Surrogate keys (`GENERATED ALWAYS AS IDENTITY`) | Source ids collide across members; surrogate keys are unique, small and independent of any one member's system. |
| `dim_student` holds a **pseudonym**, university and enrolment year only | The warehouse never needs a name or an email to answer the question (see section 5). |
| Constraints in the warehouse (`UNIQUE (university_key, source_enrolment_id)`, `CHECK` on grade and status) | The load can be re-run safely and invalid data cannot enter, even by mistake. |
| No triggers in the warehouse | It is an OLAP store loaded in batch; business rules belong to the members' OLTP systems. |

## 4. ETL procedure

| Decision | Why |
|---|---|
| One stored procedure, `CALL dw.run_etl()`, inside **one transaction** | Either the whole warehouse is reloaded or nothing changes: users never see half a load. |
| Full refresh (`TRUNCATE … RESTART IDENTITY`, then reload) | With a few hundred rows a full reload is simpler and safer than incremental loading. It behaves like SCD Type 1 (the latest value wins); history (SCD Type 2) is listed under next steps. |
| Every run logged in `dw.etl_run_log`, every rejected row kept in `dw.etl_rejects` with its reason | Accountability: anyone can see when the data was loaded and why a row is missing. |
| Reconciliation queries (`22_warehouse_checks.sql`, `13_data_quality.sql`) | **326 source enrolments = 324 loaded + 2 rejected**, per member and in total. Ten data quality checks are measured before and after the ETL. |

## 5. Security and privacy

| Decision | Why |
|---|---|
| **Pseudonymisation**: `SHA-256(university_code | student_id | secret_salt)` | Student ids are small numbers, so a hash without a salt could be reversed by hashing every possible id. The salt is generated inside the database (`gen_random_uuid()`) and stored apart in the `secure` schema; it never appears in a script. |
| Pseudonymise rather than anonymise | An early-warning system is useless if nobody can contact the student. Re-identification is possible only through `secure.reidentify()`, which needs a written reason (at least 10 characters) and logs every call. Because pseudonymised data is still personal data under GDPR, the controls below are added on top. |
| Five roles, **deny by default** (`REVOKE ALL … FROM PUBLIC`) | Least privilege: Board (aggregates only), analyst (pseudonymised rows), member staff (own university, names masked), DPO (audited re-identification), ETL (loads data). |
| **Row-level security** on the fact and student tables | Member staff see only their own university, enforced by the database rather than by each report. A `SECURITY DEFINER` helper reads the login (`session_user`) so the rule cannot be bypassed by changing role. |
| **Masking view** for member staff | Staff can work with their own students without seeing full names or emails. |
| **Small-cell suppression** (groups with fewer than 5 grades are hidden) | Prevents a Board-level figure from revealing one student's grade. |
| **k-anonymity** check on the student population | On university + enrolment year, k = 4. A generalised view (`reporting.v_student_population_k5`) raises it to k = 6, above the target of 5. |
| 17 automated access tests (`31_security_tests.sql`) | Each role is impersonated with `SET SESSION AUTHORIZATION` and the expected `ALLOWED` / `DENIED` / row count is compared with the real result: 17 of 17 pass. Demo users are created without passwords. |

## 6. GDPR and FAIR

- **Lawful basis:** public task (GDPR Art. 6(1)(e)) for public universities, legitimate interests (Art. 6(1)(f)) for a private member. Consent is not used, because a student cannot freely refuse when the university already holds their grades.
- **Principles applied in code:** data minimisation (43 personal columns in staging, 0 in the warehouse), purpose limitation (one analysis schema for one question), integrity and confidentiality, accountability (logs and tests), data protection by design (Art. 25).
- **Automated decisions (Art. 22):** the risk rule only flags students; an adviser decides what to do.
- **FAIR sharing for research:** findable (DOI and metadata), accessible (open metadata, data under a data sharing agreement), interoperable (shared dictionary, standard term codes, CSV/SQL), reusable (licence and provenance). Open releases are aggregates with k ≥ 5; the salt, the re-identification log and any direct identifier stay protected.

Full table: [GDPR_JUSTIFICATION.md](GDPR_JUSTIFICATION.md).

## 7. Analysis and risk rule

| Decision | Why |
|---|---|
| Risk points per student: fail +2, borderline grade (40–49) +1, withdrawal +1, average 10+ points below **their own university** +1. High ≥ 3, Medium 1–2 | Members grade on different levels (averages from 69.1 to 84.7). A fixed cut-off would flag students at only 2 members; a relative rule flags students at 6 of 7. A fail counts double because the credits are already lost. |
| Modules ranked only when they have at least 5 grades | Avoids calling a module "weakest" because of one student. |
| Alliance average computed over all grades (75.0), not as an average of the seven university averages (77.8) | An average of averages gives a 6-student member the same weight as a 40-student member. |
| Tableau Public fed by CSV exports of pseudonymised views | Tableau Public cannot connect to PostgreSQL. Only pseudonymised or aggregated data is exported. |

## 8. Recommended architecture

| Decision | Why |
|---|---|
| Managed PostgreSQL in an EU cloud region (Ireland) | Cost shared by seven members as OpEx instead of one member buying servers; backups, failover and point-in-time recovery included; data stays in the EU. Lock-in is reduced by using standard PostgreSQL. |
| Synchronous standby + asynchronous read replica | The standby means no committed grade is lost (RPO ≈ 0); the replica keeps Tableau queries off the primary. Replication is not a backup, so point-in-time recovery is kept as well. |
| Partition by university, **no sharding yet** | 324 rows fit on one server. Sharding by university would create a hot shard (one member holds 54% of the rows, the smallest 1.9%). `50_partitioning_demo.sql` shows list partitioning and partition pruning. |
| NoSQL only where it fits | Neo4j for prerequisite chains (variable-length paths), MongoDB for attendance events (high volume, varying fields). Grades stay relational: consistency first. |

Full recommendation with trade-offs: [RECOMMENDATION.md](RECOMMENDATION.md). Effort and impact estimates: [BUSINESS_IMPACT.md](BUSINESS_IMPACT.md).

## Limitations and next steps

- **Small, fictional data:** 108 students and 209 graded enrolments. Findings are signals, not statistically tested results.
- **One member has no valid grades** (only one out-of-range value, which is rejected), so its students cannot be scored for risk.
- **One member records graded enrolments as `Active`** and has terms up to 2027-28; the shared rule (graded = `Completed`) hides this rather than fixing it at the source.
- **Term mapping depends on each member's explanation** of their labels; it is documented in `term_map` but cannot be verified from the data alone.
- **Full refresh, no history:** a module moving department overwrites the old value. Next step: SCD Type 2 on `dim_module` and incremental loading.
- **The salt lives in the same database** as the warehouse (in a restricted schema). In production it would sit in a secrets manager or KMS, and rotating it would require re-pseudonymising.
- **Risk weights are a judgement**, not a validated model. Next step: test the rule against real outcomes (who actually failed or left).
- **Tableau Public is not live:** it uses CSV extracts. With real student data, only the aggregated files would be published.

## References

- Brewer, E. (2012) ‘CAP twelve years later: how the “rules” have changed’, *Computer*, 45(2), pp. 23–29.
- Data Protection Commission (2019) *Guidance on Anonymisation and Pseudonymisation*. Dublin: DPC.
- European Parliament and Council (2016) *Regulation (EU) 2016/679 (General Data Protection Regulation)*.
- Kimball, R. and Ross, M. (2013) *The Data Warehouse Toolkit*. 3rd edn. Indianapolis: Wiley.
- PostgreSQL Global Development Group (2026) *PostgreSQL Documentation: Row Security Policies; Table Partitioning*.
- Sweeney, L. (2002) ‘k-anonymity: a model for protecting privacy’, *International Journal of Uncertainty, Fuzziness and Knowledge-Based Systems*, 10(5), pp. 557–570.
- Wilkinson, M.D. et al. (2016) ‘The FAIR Guiding Principles for scientific data management and stewardship’, *Scientific Data*, 3, 160018.
