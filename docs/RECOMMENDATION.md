# University Campus Alliance – Architecture Recommendation

**Recommendation in one line:**
Run the alliance warehouse on a **managed PostgreSQL service in an EU cloud region (Ireland)**, with a
**synchronous standby + an asynchronous read replica**, **partitioned by university (no sharding yet)**, and
add **NoSQL only where the data is not tabular** (graph for prerequisites, documents for attendance/events).

---

## 1. What the alliance needs (requirements)

| Requirement | Why it matters |
|---|---|
| **GDPR / data residency** | Grades and student data are personal data; they should stay in the EU |
| **Availability during term** | The early-warning dashboard is used every week; exam periods are critical |
| **Small, shared IT budget** | 7 members, no shared data centre, no dedicated DBA team |
| **Growth** | Today: 108 students, 324 enrolments. Real members: tens of thousands per year, plus new members |
| **Read-heavy workload** | Data is loaded in batch (ETL), then read many times by Tableau and the Board (OLAP) |

---

## 2. Cloud or on-premises? → **Cloud (managed PostgreSQL, EU region)**

| Criterion | On-premises | Cloud (managed DBaaS) |
|---|---|---|
| **Cost model** | CapEx: buy servers up front, one member hosts for all | OpEx: pay per use, shared fairly by the 7 members |
| **Who hosts?** | One member's data centre – political and single point of failure | Neutral ground: no member "owns" the others' data |
| **Availability** | Members must build standby servers themselves | Multi-AZ high availability, automated backups and point-in-time recovery |
| **Scalability** | Buy hardware for the peak | Scale up for exam periods, down in summer |
| **Skills** | Needs a DBA at the hosting member | Patching, backups and failover handled by the provider |
| **Data residency (GDPR)** | Full physical control | Choose an EU region (e.g. Ireland); encryption at rest and in transit |
| **Control / lock-in** | Full control | Some dependency on the provider – reduced by using **standard PostgreSQL** (portable) |

**Decision:** cloud wins on cost sharing, neutrality, availability and skills. To keep control:
- Keep the database engine **standard PostgreSQL** (the same scripts run on-premises or in any cloud).
- Use an **EU region** and a **Data Processing Agreement** with the provider (GDPR Art. 28).
- **Hybrid model:** each member keeps its own operational (OLTP) system where it is today; only the
  **pseudonymised** alliance warehouse lives in the cloud. The secret pseudonymisation key stays in the
  `secure` schema, accessible only to the ETL role and the DPO.

---

## 3. Replication → **1 synchronous standby + 1 asynchronous read replica**

```
            ETL (batch load)
                  │
           ┌──────▼──────┐   synchronous    ┌──────────────┐
           │   PRIMARY   │ ───────────────► │   STANDBY    │  (other availability zone)
           │ (read/write)│                  │ failover only │  RPO ≈ 0
           └──────┬──────┘                  └──────────────┘
                  │ asynchronous
           ┌──────▼──────┐
           │ READ REPLICA│ ◄── Tableau, Board reports, analysts
           └─────────────┘     (seconds of lag are acceptable)
```

| Choice | Reason |
|---|---|
| **Synchronous standby** | Every committed transaction exists on two servers → **no data loss** if the primary fails (RPO ≈ 0); automatic failover keeps downtime short (low RTO) |
| **Asynchronous read replica** | Dashboards read from the replica, so heavy queries never slow down the ETL. A few seconds of delay does not matter for weekly reports |
| **Backups + point-in-time recovery** | Replication copies mistakes too (a wrong `DELETE` is replicated instantly) – backups are still needed |

---

## 4. Sharding → **Not now. Partition by university today; shard only if one server is not enough**

- **Today:** 324 rows – a single PostgreSQL server handles **millions** of rows without sharding.
  Sharding now would add cost and complexity (cross-shard joins, distributed transactions) with no benefit.
- **Partitioning now (proved in `50_partitioning_demo.sql`):** the fact table split **by university**.
  A query for one member reads **only that member's partition** (partition pruning) – faster queries, and
  old terms can be archived per partition.
- **If we shard later, the shard key is `university`**, because:
  - most queries filter by one university (member dashboards, row-level security)
  - each member's data stays together → data locality and simpler GDPR requests per member
- **Risk – skew / hot shard:** the demo shows one member holds **54%** of all rows and another **1.9%**.
  With a simple "one member per shard" design, the biggest member's node would be overloaded.
  **Mitigation:** group small members on the same shard, or use **hash sharding on `student_key`**
  inside large members. Tooling: a PostgreSQL extension such as **Citus** keeps it SQL-compatible.

---

## 5. NoSQL → **Polyglot persistence: relational core, NoSQL only where it fits better**

| Data | Best model | Why |
|---|---|---|
| **Grades, enrolments, KPIs** (this warehouse) | **Relational (PostgreSQL)** | Structured, needs ACID, joins and SQL for Tableau – **keep it relational** |
| **Prerequisite pathways** (which chains slow students down) | **Graph (Neo4j)** | Variable-length paths (`MATCH p = (m)-[:REQUIRES*]->(x)`) are natural in a graph, complex with recursive SQL |
| **Attendance, LMS clicks, support case notes** | **Document (MongoDB)** | High-volume, semi-structured events whose fields differ by member – flexible schema, easy horizontal scaling |
| **Dashboard cache / session data** | Key-value (e.g. Redis) – optional | Very fast reads of pre-computed KPIs |

Members already built **MongoDB** and **Neo4j** versions of their universities in Assessment 1, so the
skills exist inside the alliance. **CAP theorem trade-off:** for grades we choose **consistency** (a student
must never see two different marks); for attendance events we can accept **eventual consistency** in
exchange for availability and scale.

---

## 6. Roadmap

| Phase | When | What |
|---|---|---|
| **1. Pilot** | Next term | Managed PostgreSQL in an EU region; migrate `alliance_db` as it is (same scripts); roles and RLS as in Part 3 |
| **2. Resilience** | +3 months | Synchronous standby in a second zone, async read replica for Tableau, automated backups, ETL scheduled nightly |
| **3. Scale** | When a member joins or data passes ~tens of millions of rows | Partition the fact table by university (already proved); evaluate sharding only if one node is not enough |
| **4. New signals** | +6–12 months | MongoDB for attendance/LMS events, Neo4j for prerequisite pathways, both feeding risk signals into the warehouse |

---

## 7. Trade-offs of this architecture (consistency, cost, latency)

| Choice | What we gain | What we pay | Why it is still right for us |
|---|---|---|---|
| **Synchronous standby** | Consistency: no committed grade is ever lost (RPO ≈ 0) | Latency: every write waits for the standby (a few ms); cost: a second server | Writes are a nightly batch ETL, so a few ms per write do not matter; losing grades would |
| **Asynchronous read replica** | Low latency for Tableau; the ETL is never slowed by dashboards | Consistency: the replica can be seconds behind | The Board reads weekly KPIs; seconds of lag are invisible |
| **Managed cloud (OpEx)** | No hardware, HA and backups included, cost shared by 7 | Monthly bill, provider lock-in, data egress fees | Standard PostgreSQL keeps us portable; our data volume is small |
| **No sharding (partition only)** | Simple SQL, joins and transactions on one node | One node is the limit for growth | 324 rows today; partitioning is already proved, sharding can come later |
| **Sharding later by university** | Data locality per member, simpler GDPR requests | Skew: one member has 54% of rows (hot shard); cross-shard queries are slower | Mitigate by grouping small members or hash sharding inside big ones |
| **CAP – grades vs events** | Grades: consistency first (CP) | Lower availability during a network partition | A student must never see two different marks |
|  | Attendance events (MongoDB): availability first (AP) | Eventual consistency | A late attendance click does not change a decision |

## 8. Sharing data with researchers – the FAIR principles

| Principle | What the alliance would do |
|---|---|
| **Findable** | Publish a dataset record with a persistent identifier (DOI) and rich metadata in a repository (e.g. Zenodo or an institutional repository) |
| **Accessible** | Metadata open to everyone; the data itself through a standard protocol (HTTPS / SQL) and **controlled access**: a data access committee and a data sharing agreement |
| **Interoperable** | Our shared data dictionary (`integration.data_dictionary`), standard term codes (`2025-26 S1`), open formats (CSV, SQL) |
| **Reusable** | A clear licence (CC BY 4.0 for aggregated tables), provenance (ETL scripts, `dw.etl_run_log`), README and data quality notes |

**What researchers can get:** aggregated, k ≥ 5 tables (`reporting` views, `reporting.v_student_population_k5`)
openly; pseudonymised row-level data only inside a controlled environment, under a data sharing agreement.

**What must stay protected:** the secret salt (`secure.pseudonym_key`), the re-identification function and log,
names, emails and any field outside the agreed purpose. "FAIR" does not mean "open": data should be
**as open as possible, as closed as necessary**.
