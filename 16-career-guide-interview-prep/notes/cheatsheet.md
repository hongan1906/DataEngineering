# Course 16 — Interview prep cheat sheet

## STAR answer template
```text
Situation: <where, when, context — 1-2 sentences>
Task:      <what I was responsible for>
Action:    <what I did — tools, decisions, why>
Result:    <measurable outcome + what I learned>
```
Prepare 5 stories: a success, a failure, a conflict, a time you learned fast, a time you improved a process with data.

## Tell me about yourself (90 seconds)
```text
Past:    <experience in one line, the strongest thread>
Present: <what I'm doing now and the skills I'm building — certificate, projects>
Future:  <why this role / company fits the next step>
```

## SQL questions to practise (write them without help)
```sql
-- 1. Second-highest value
SELECT MAX(salary) FROM employees WHERE salary < (SELECT MAX(salary) FROM employees);

-- 2. Top N per group (window function)
SELECT * FROM (
  SELECT e.*, ROW_NUMBER() OVER (PARTITION BY dept ORDER BY salary DESC) AS rn FROM employees e
) t WHERE rn <= 3;

-- 3. Find duplicates
SELECT email, COUNT(*) FROM customers GROUP BY email HAVING COUNT(*) > 1;

-- 4. Running total
SELECT order_date, amount, SUM(amount) OVER (ORDER BY order_date) AS running_total FROM orders;

-- 5. Month-over-month change
SELECT month, sales, sales - LAG(sales) OVER (ORDER BY month) AS change FROM monthly_sales;

-- 6. Customers with no orders
SELECT c.* FROM customers c LEFT JOIN orders o USING (customer_id) WHERE o.order_id IS NULL;
```

## Python questions to practise
```python
# count words, ignore case
from collections import Counter
Counter(text.lower().split()).most_common(5)

# dedupe while keeping order
list(dict.fromkeys(items))

# read a big CSV in chunks
for chunk in pd.read_csv("big.csv", chunksize=100_000):
    process(chunk)
```

## Data system design — answer outline
1. **Clarify**: sources, volume/day, latency (batch vs real time), consumers, SLAs.
2. **Ingest**: batch (Airflow + extract) or stream (Kafka).
3. **Store**: raw zone (lake/object storage) → modelled warehouse (star schema).
4. **Transform**: SQL/dbt or Spark; incremental, idempotent.
5. **Serve**: BI dashboards, APIs, ML features.
6. **Operate**: monitoring, data-quality tests, alerting, access control, cost.
7. **Trade-offs**: say what you'd choose and why, and what you'd change at 10× scale.

## Before each interview
- [ ] Re-read the job ad and map each requirement to a project or story
- [ ] Research company, products, data stack (job ad, engineering blog)
- [ ] Prepare 3 questions for them
- [ ] Have GitHub links ready; be able to explain every line of your projects
- [ ] Test camera/mic for remote interviews
