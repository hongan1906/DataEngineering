# Course 15 — Generative AI: Elevate your Data Engineering Career: theory review

## 1. Generative AI basics
- **Generative AI** creates new content (text, code, images, synthetic data) from patterns learned in training data.
- **Large language models (LLMs)**: transformer models trained on huge text corpora that predict the next token. Examples: GPT, Claude, Gemini, Llama, IBM Granite.
- Key terms: **token**, **context window**, **temperature** (randomness), **hallucination** (confident but wrong output), **fine-tuning**, **embeddings**, **RAG** (retrieval-augmented generation: fetch relevant documents and give them to the model).

## 2. Prompt engineering
- Be specific: role, task, context, constraints, output format.
- Techniques: **zero-shot** (just ask), **few-shot** (give examples), **chain-of-thought** (ask for reasoning steps), iterative refinement.
- Give the schema, sample rows and the SQL dialect when asking for queries.
- Always **verify** output: run the code, check results against known numbers.

## 3. Where GenAI helps a data engineer
| Area | Use |
|---|---|
| Data generation | **Synthetic data** for testing pipelines when real data is private or scarce |
| Data modelling | Draft ERDs / star schemas from business requirements |
| SQL | Write, explain, optimise and translate queries between dialects |
| Pipelines | Generate ETL code, Airflow DAG skeletons, shell commands, regex |
| Data quality | Suggest validation rules, find anomalies, standardise messy text (addresses, product names) |
| Documentation | Data dictionaries, README files, comments, lineage descriptions |
| Warehousing / BI | Suggest aggregations, explain query plans, draft dashboard layouts |
| Learning | Explain unfamiliar code or errors |

## 4. Synthetic data
- Mimics the statistical properties of real data without exposing personal information.
- Uses: test pipelines, augment small datasets, share data safely.
- Risks: may not capture rare edge cases; can still leak patterns if generated from sensitive data — validate distributions.

## 5. Risks and responsible use
- **Hallucinations** → wrong SQL or invented columns; test everything.
- **Privacy / confidentiality**: don't paste customer data, credentials or proprietary code into public tools; follow company policy and **GDPR**.
- **Bias** in training data → biased outputs.
- **Security**: generated code may have vulnerabilities (e.g. SQL injection) — review it.
- **Copyright / licensing** of generated content.
- Keep a human in the loop for decisions.

## 6. Career impact
- AI automates boilerplate (writing simple SQL, docs) → the engineer's value moves to **design, data quality, governance, understanding the business**.
- Data engineers also build the data foundations for AI: clean pipelines, vector databases, feature stores, RAG pipelines.

## Course project
Hands-on labs using GenAI to: generate synthetic datasets, design a database/warehouse schema, write and optimise SQL queries, build ETL steps, and document a data pipeline — verifying every output.

## Interview questions
1. **How do you use GenAI in your data work responsibly?** Draft → verify by running/testing → never share sensitive data.
2. **What is RAG?** Retrieve relevant documents and add them to the prompt so the model answers from your data.
3. **What is synthetic data good for?** Testing and sharing without exposing real personal data.
4. **What is a hallucination and how do you guard against it?** Plausible but wrong output; validate against schema and results.
