# Course 11 — Introduction to NoSQL Databases: theory review

## 1. Why NoSQL
- "Not only SQL": non-relational stores designed for **scale-out**, **flexible schemas**, high availability and specific access patterns.
- Grew with web-scale apps (Google Bigtable, Amazon Dynamo papers).
- Trade-offs: usually weaker joins/transactions, data modelled around **queries**, not normalisation.

## 2. Four NoSQL categories
| Category | Data shape | Examples | Good for |
|---|---|---|---|
| **Key-value** | key → opaque value | Redis, DynamoDB | Cache, sessions, carts |
| **Document** | JSON/BSON documents | MongoDB, Cloudant, CouchDB | Catalogs, content, flexible records |
| **Wide-column** | rows with dynamic columns, grouped by partition | Cassandra, HBase | Huge write volume, time series, IoT |
| **Graph** | nodes + edges | Neo4j, JanusGraph | Relationships, recommendations, networks |

## 3. CAP and BASE
- **CAP theorem**: during a network **P**artition, a distributed system must choose **C**onsistency or **A**vailability.
  - MongoDB (default) leans CP; Cassandra leans AP (tunable).
- **ACID** (RDBMS) vs **BASE**: Basically Available, Soft state, Eventually consistent.
- **Eventual consistency**: replicas converge over time.

## 4. Distributed concepts
- **Sharding / partitioning**: split data across nodes by a key (horizontal scaling).
- **Replication**: copies on several nodes for availability and read scaling.
- **Scale up** (bigger server) vs **scale out** (more servers).

## 5. MongoDB
- **Database → collection → document**. Documents are BSON with an `_id` primary key.
- Schema-flexible, but plan structure: **embed** related data (read together) vs **reference** (shared/large/many-to-many).
- **Indexes** (single, compound) speed up queries; check with `explain()`.
- **Aggregation pipeline**: stages like `$match`, `$group`, `$sort`, `$project`, `$limit`, `$lookup`.
- **Replica set**: primary + secondaries, automatic failover. **Sharded cluster** for scale.
- Tools: `mongosh`, `mongoimport`, `mongoexport`, Compass, Atlas (cloud).

## 6. Apache Cassandra
- Masterless **ring** of nodes (peer-to-peer), no single point of failure; very fast writes.
- **Keyspace** (≈ database, defines replication) → **table**.
- **Primary key = partition key + clustering columns**: partition key decides which node; clustering columns sort rows within a partition.
- **Query-first modelling**: one table per query pattern, denormalise, no joins; filter on the partition key.
- **Tunable consistency**: per query (`ONE`, `QUORUM`, `ALL`).
- Replication strategies: `SimpleStrategy` (one data centre, labs) vs `NetworkTopologyStrategy` (production).
- Secondary indexes exist but are inefficient for low-cardinality columns at scale.
- CQL looks like SQL, but behaves differently (no joins, limited `WHERE`).

## 7. IBM Cloudant
- Managed document DB on IBM Cloud, based on **Apache CouchDB**; HTTP/JSON API.
- Documents have `_id` and `_rev` (revision, used for conflict handling); queries with **Cloudant Query** (Mango selectors) and indexes; **MapReduce views**; replication/sync.

## 8. Choosing a store
- Need joins/transactions → RDBMS. Flexible product attributes → document. Massive writes, always on → Cassandra. Relationships → graph. Lightning-fast lookups → key-value.
- Many systems use **polyglot persistence**: several stores, each for what it does best.

## Course project
Move movie data between databases: import `movies.json` into **MongoDB**, query/aggregate, export selected fields to CSV, import that CSV into **Cassandra**, create an index and query; also work with **Cloudant**. (See `../project/`.)

## Interview questions
1. **Four types of NoSQL with an example use case each.**
2. **Explain CAP.** In a partition, choose consistency or availability.
3. **Embed vs reference in MongoDB?** Embed when read together and bounded; reference when shared or growing without limit.
4. **Partition key vs clustering column?** Where the row lives vs how it's sorted within the partition.
5. **Why "query-first" modelling in Cassandra?** No joins; efficient reads only by partition key, so tables are built per query.
