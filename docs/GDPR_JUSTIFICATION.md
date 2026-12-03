# University Campus Alliance – Privacy choices justified with GDPR

All seven members are **joint controllers** of the alliance warehouse (GDPR Art. 26): they decide together why
and how the combined data is used, so they sign a joint-controller agreement that says who answers data
subject requests. The cloud provider is a **processor** under a Data Processing Agreement (Art. 28).

## 1. Lawful basis (Art. 6)

| Processing | Lawful basis | Why |
|---|---|---|
| Combining grades and enrolments to find weak modules and at-risk students | **Art. 6(1)(e) – public task** for public universities; **Art. 6(1)(f) – legitimate interests** for a private member (with a written legitimate interests assessment) | Supporting students to progress is part of a university's educational role. Consent is **not** used: students cannot freely refuse when the university holds their grades, so consent would not be valid |
| Re-identifying a flagged student so an adviser can contact them | Same basis, limited to the student's **own** university | Only the DPO can reverse a pseudonym, with a written reason, and every reversal is logged |
| Sharing data with researchers | Art. 6(1)(e) or (f) + **Art. 89 safeguards** (pseudonymisation, minimisation) | Research is a compatible purpose when safeguards are in place (Art. 5(1)(b)) |

No special category data (Art. 9) is processed: no health, ethnicity or religion fields exist in any member database.

## 2. How each GDPR principle is applied in our scripts

| GDPR principle / article | What we did | Where |
|---|---|---|
| **Data minimisation** – Art. 5(1)(c) | Names, emails, birth dates and phone numbers are never loaded; the warehouse holds only a pseudonym, university and enrolment year. 43 personal columns in staging → 0 in `dw` | `21_etl.sql`, `13_data_quality.sql` check 9 |
| **Purpose limitation** – Art. 5(1)(b) | The `analysis` schema answers one question (student success); other uses need a new decision | `40_analysis_views.sql` |
| **Integrity and confidentiality** – Art. 5(1)(f) and **security of processing** – Art. 32 | Pseudonymisation (SHA-256 + secret salt), roles, row-level security, masking, encryption in the cloud | `21_etl.sql`, `30_security.sql` |
| **Pseudonymisation** – Art. 4(5) | The secret salt is kept separately in the `secure` schema; without it the pseudonym cannot be linked back | `secure.pseudonym_key` |
| **Accountability** – Art. 5(2) | ETL run log, rejects table, re-identification log, automated security tests | `dw.etl_run_log`, `secure.reidentification_log`, `31_security_tests.sql` |
| **Data protection by design and by default** – Art. 25 | Deny by default: `REVOKE ALL FROM PUBLIC`, each role gets only what it needs (least privilege) | `30_security.sql` |
| **Automated decisions** – Art. 22 | The risk rule only **flags** students; an adviser decides what to do, so there is no decision based solely on automated processing | `analysis.v_student_risk` |
| **Storage limitation** – Art. 5(1)(e) | Proposed: keep warehouse rows for the student's programme + 1 year, then keep only aggregated KPIs | Policy (Recommendation) |

## 3. Why pseudonymise and not anonymise?

- **Anonymised** data (Recital 26) is outside GDPR, but nobody could ever contact an at-risk student – the
  early warning would be useless.
- **Pseudonymised** data is still personal data, so GDPR applies in full – that is why we added roles, RLS,
  masking, audit logs and k-anonymity on top.
- **Anonymous outputs where possible:** the Board only sees aggregates, groups with fewer than 5 grades are
  suppressed, and the population view is generalised to **k ≥ 5** (`32_k_anonymity.sql`: k = 4 before, 6 after).

## 4. Who sees what (roles)

| Role | Can see | Cannot do | Principle |
|---|---|---|---|
| `alliance_board` | Aggregated KPIs (`reporting` views) | See any student row or pseudonym | Minimisation |
| `alliance_analyst` | Pseudonymised rows of all members | See names or reverse a pseudonym | Pseudonymisation, Art. 32 |
| `alliance_member_staff` | Own university only, names masked | See other members' students (RLS) | Purpose limitation, confidentiality |
| `alliance_dpo` | Can re-identify with a logged reason | Re-identify without a reason (≥ 10 characters) | Accountability |
| `alliance_etl` | Loads the warehouse, uses the salt | Read reports | Least privilege |
