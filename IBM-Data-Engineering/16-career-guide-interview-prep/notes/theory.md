# Course 16 — Data Engineering Career Guide and Interview Preparation: review

## 1. The job market and roles
- Titles: Data Engineer, ETL Developer, Analytics Engineer, Big Data Engineer, Data Platform Engineer, Cloud Data Engineer.
- Entry-level expectations: SQL (strong), Python, one database family, ETL/pipeline concepts, Linux, Git, cloud basics, communication.
- Adjacent experience counts: supply chain / procurement data (ERP, S&OP, forecasting) is real domain knowledge — combine it with the technical portfolio.

## 2. Portfolio
- 3–5 projects that show the full chain: ingest → store → transform → serve.
- Each repo: clear README (problem, architecture diagram, how to run, results, what I learned), clean code, no secrets, screenshots.
- Prefer at least one project **beyond the course** with your own dataset/domain.

## 3. Resume and LinkedIn
- Tailor to each job ad: mirror its key skills honestly.
- Bullet = **action + tool + result** ("Built an incremental Python ETL syncing MySQL to PostgreSQL, reducing daily load from full reload to only new rows").
- Put links to GitHub and the certificate; keep it 1–2 pages.
- LinkedIn: headline with target role + key tools, featured projects, posts about what you build.

## 4. Networking and job search
- Informational conversations, meetups, alumni, recruiters; follow companies you want.
- Track applications (company, role, date, status, contact, follow-up).

## 5. Interview process
1. Recruiter screen — motivation, background, logistics.
2. Technical screen — SQL live coding, Python, concepts.
3. Take-home or live case — build a small pipeline/model a schema.
4. System design (for data) — design a pipeline/warehouse for a scenario.
5. Behavioural — teamwork, conflict, failures.
6. Final / hiring manager — fit, questions for them.

## 6. Answering techniques
- **STAR** for behavioural questions: **S**ituation, **T**ask, **A**ction, **R**esult (quantify the result).
- For design questions: clarify requirements (volume, latency, users) → propose architecture → discuss trade-offs → mention monitoring, data quality, security.
- For SQL live coding: restate the question, ask about edge cases (NULLs, duplicates), write step by step, test with a small example.
- Think aloud; it's fine to say what you'd look up.

## 7. Common technical questions (cross-course)
| Topic | Question | Where reviewed |
|---|---|---|
| SQL | Joins, GROUP BY vs HAVING, window functions, second-highest value | Course 5 |
| Modelling | Normalisation, star vs snowflake, SCD types, grain | Courses 4, 9 |
| ETL | ETL vs ELT, incremental loads, idempotency | Courses 3, 8, 14 |
| Orchestration | Airflow DAG, scheduler vs executor, retries | Course 8 |
| Streaming | Kafka topics, partitions, consumer groups | Course 8 |
| NoSQL | CAP, document vs wide-column, Cassandra keys | Course 11 |
| Big data | Spark lazy evaluation, shuffles, Parquet | Course 12 |
| DBA | Backups, indexes, EXPLAIN | Course 7 |

## 8. Questions to ask the interviewer
- What does the data stack look like and what's changing in the next year?
- How are data quality and on-call handled?
- What would success look like after 3 and 12 months?
- How do data engineers work with analysts and the business?

## 9. Offer and first months
- Compare total package, learning opportunities, team and tech stack; negotiate politely with market data.
- First 90 days: learn the business and data flows, document what you learn, ship a small improvement early.
