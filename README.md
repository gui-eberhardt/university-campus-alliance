# University Campus Alliance – Student Success Warehouse

**Seven university databases, one privacy-safe data warehouse.** A team of seven integrated seven independently designed PostgreSQL databases into one star schema, pseudonymised every student before the data was shared, and built a Tableau dashboard that answers a Board question: *where are grades weakest, and which students should get support early?*

![Tableau dashboard](docs/images/dashboard.png)

**Live dashboard:** [University Campus Alliance – Student Success Early Warning on Tableau Public](https://public.tableau.com/app/profile/guilherme.eberhardt/viz/UniversityCampusAlliance-StudentSuccess/AllianceDashboard)

> This is **Part 2**. Part 1, [University Data Platform](https://github.com/gui-eberhardt/university-data-platform), is the single-university database (PostgreSQL, MongoDB, Neo4j) that became one of the seven sources here.

---

## Architecture

```text
   7 member databases (PostgreSQL, 7 different designs, fictional data)
   GUI   ROB   CAR   STE   MIL   ROG   OSC
    │     │     │     │     │     │     │
    ▼     ▼     ▼     ▼     ▼     ▼     ▼
 ┌──────────────────────────────────────────────┐
 │ STAGING      stg_<member>: raw copy, 61 tables │  sql/01_staging
 └──────────────────────────────────────────────┘
                        │
 ┌──────────────────────────────────────────────┐
 │ INTEGRATION  data dictionary, term/status maps,│  sql/02_integration
 │              views that flag bad rows          │
 └──────────────────────────────────────────────┘
                        │  CALL dw.run_etl()  (one transaction, logged)
 ┌──────────────────────────────────────────────┐
 │ WAREHOUSE    star schema: fact_enrolment +     │  sql/03_warehouse
 │              4 dimensions, students pseudonymised│
 └──────────────────────────────────────────────┘
                        │
 ┌──────────────────────────────────────────────┐
 │ SECURITY     roles, row-level security, masking,│  sql/04_security
 │              suppression, k-anonymity, tests    │
 └──────────────────────────────────────────────┘
                        │
 ┌──────────────────────────────────────────────┐
 │ ANALYSIS     risk rule, module KPIs → CSV       │  sql/05_analysis
 └──────────────────────────────────────────────┘
                        │
                 Tableau Public                     tableau/
```

## Technical highlights

- **Star schema at enrolment grain.** `fact_enrolment` (one student × one module × one term, 324 rows) with `dim_university`, `dim_term`, `dim_module` and `dim_student`, surrogate keys and `CHECK` / `UNIQUE` constraints.
- **ETL as a stored procedure.** `CALL dw.run_etl()` reloads the warehouse in one transaction, logs every run and keeps every rejected row with its reason. **326 source enrolments = 324 loaded + 2 rejected**, reconciled per member.
- **Conflict resolution between seven designs.** A shared data dictionary (23 attributes, 49 mappings); 20 term labels mapped to 8 standard terms (`2025-S2` at one member and `2025-2` at another meant different semesters); 11 status labels mapped to 3.
- **Pseudonymisation with SHA-256 and a secret salt.** Students are identified only by `SHA-256(university | id | salt)`; the salt is generated inside the database and never appears in a script. Re-identification needs a written reason and is logged.
- **Row-level security and masking.** Member staff see only their own university's students, with names masked; the Board sees aggregates only, and groups under 5 grades are suppressed.
- **k-anonymity.** Measured on the student population (k = 4) and raised to k = 6 by generalisation.
- **Access tested, not assumed.** 17 automated tests impersonate each role and compare the expected and actual result: 17 of 17 pass.

| Star schema | ETL reconciliation |
|---|---|
| ![Star schema](docs/images/star_schema.png) | ![ETL reconciliation](docs/images/etl_reconciliation.png) |

| Data quality before and after the ETL | k-anonymity as quasi-identifiers are added |
|---|---|
| ![Data quality](docs/images/data_quality.png) | ![k-anonymity](docs/images/k_anonymity.png) |

![Security tests: 17 of 17 pass](docs/images/security_tests.png)

## Findings from the data

- **Business is the weakest subject area:** average grade 70.0 and pass rate 88.9%, against 76.4 and 96.1% in Computing. **8 of the 12 fails** are in Business modules, and Business is below Computing at 5 of the 6 members that teach both.
- **The weakest modules** (5 or more grades) are Business Ethics (65.3), Statistics in Business (68.3) and Principles of Management (77.8% pass rate).
- **Members grade on different levels** (university averages from 69.1 to 84.7), so the risk rule compares each student with their own university. It flags **22 of 108 students** (6 high risk, 16 medium) at 6 of the 7 members.
- **Recommendation to the Board:** a shared Business support programme, a termly review of flagged students, and shared marking criteria. Estimated at about 32 staff hours per term ([BUSINESS_IMPACT.md](docs/BUSINESS_IMPACT.md)).

## Repository structure

```text
data/source/      the 7 member databases as CSV, one folder per member (fictional)
data/tableau/     pseudonymised and aggregated exports used by the dashboard
data/             data_dictionary.csv, source_mapping.csv
sql/01_staging            00 → 08  one schema per member + row-count checks
sql/02_integration        10 → 13  dictionary, maps, integration views, data quality
sql/03_warehouse          20 → 22  star schema, ETL procedure, reconciliation
sql/04_security           30 → 32  roles, RLS, masking, re-identification, tests, k-anonymity
sql/05_analysis           40 → 41  risk rule, module KPIs, Tableau exports
sql/06_recommendation     50       partitioning and skew demo
tableau/          university_campus_alliance.twbx (data extract included)
docs/             DECISIONS.md, GDPR_JUSTIFICATION.md, RECOMMENDATION.md, BUSINESS_IMPACT.md,
                  data_dictionary.pdf, images/
```

## How to run

**PostgreSQL 16+** (tested on 16 and 18). From the repository root:

```bash
psql -d postgres -f sql/01_staging/00_create_database.sql

psql -d alliance_db \
  -f sql/01_staging/01_stg_guilherme.sql -f sql/01_staging/02_stg_roberto.sql \
  -f sql/01_staging/03_stg_carolina.sql  -f sql/01_staging/04_stg_stephanie.sql \
  -f sql/01_staging/05_stg_mile.sql      -f sql/01_staging/06_stg_rogelio.sql \
  -f sql/01_staging/07_stg_oscar.sql     -f sql/01_staging/08_staging_checks.sql \
  -f sql/02_integration/10_integration.sql -f sql/02_integration/11_integration_checks.sql \
  -f sql/02_integration/12_before_after.sql \
  -f sql/03_warehouse/20_warehouse_schema.sql -f sql/03_warehouse/21_etl.sql \
  -f sql/03_warehouse/22_warehouse_checks.sql -f sql/02_integration/13_data_quality.sql \
  -f sql/04_security/30_security.sql -f sql/04_security/31_security_tests.sql \
  -f sql/04_security/32_k_anonymity.sql \
  -f sql/05_analysis/40_analysis_views.sql -f sql/05_analysis/41_export_for_tableau.sql \
  -f sql/06_recommendation/50_partitioning_demo.sql
```

Expected: 61/61 staging checks `OK`, 324 rows in `dw.fact_enrolment`, every member `OK` in the reconciliation, 17/17 security tests `PASS`. The whole sequence was tested on an empty database with `ON_ERROR_STOP`. Every script is idempotent, and `30_security.sql` must be re-run after the warehouse is rebuilt. In pgAdmin, open each file in the same order and press F5.

**Tableau:** open `tableau/university_campus_alliance.twbx` (data extract included), or use the live link above. The pseudonyms in `data/tableau/` change whenever the warehouse is rebuilt, because each build generates a new salt.

## Design decisions

The reasoning behind each choice (staging per member, conflict resolution, star schema, ETL, security, GDPR and FAIR, recommended architecture) and the known limitations are in **[docs/DECISIONS.md](docs/DECISIONS.md)**.

## Team and contributions

A group project of seven students for the *Data Management* module. Each member designed their own university database in an earlier assignment, mapped it into the shared data dictionary, and owned one more part:

| Member | Part owned |
|---|---|
| **Guilherme Eberhardt dos Santos** | **Staging and the ETL in SQL**: one staging schema per member, row-count checks, the `dw.run_etl()` procedure, reconciliation and the data quality checks |
| Roberto Gabriel Triviño Valdebenito | The Board question and the recommendation to the Board |
| Carolina Paz Castillo Ortega | Data dictionary and resolution of the integration conflicts |
| Rogelio Alberto Fuentes Zelaya | Star schema design |
| Karla Milene Castro Vargas | Privacy and security: pseudonymisation, roles, row-level security, k-anonymity, GDPR |
| Stephanie Regina Menezes Silva | Analysis and the Tableau dashboard |
| Jose Oscar Angelares Gonzales | Architecture: cloud, replication, sharding, NoSQL and FAIR data sharing |

## About

Built for the *Data Management* module of the Higher Diploma in Science in Data Analytics at City College Dublin (2026). All data is fictional: the students, staff and grades were invented by the team, and email addresses use reserved `.example` domains. Published with the agreement of all seven members.

I used Claude (Anthropic) as a tutor and coding assistant. I ran, tested and validated every script on my own PostgreSQL database.

**Previous project (Part 1):** [University Data Platform](https://github.com/gui-eberhardt/university-data-platform), one university modelled in PostgreSQL, MongoDB and Neo4j.
