# Course 11 — MongoDB, Cassandra and Cloudant cheat sheet

## MongoDB shell (mongosh)
```javascript
show dbs; use catalog; show collections
db.electronics.insertOne({ type: "laptop", model: "X1", screen_size: 14 })
db.electronics.insertMany([{...}, {...}])

db.electronics.find({ type: "laptop" })
db.electronics.find({ screen_size: { $gt: 6 } }, { model: 1, _id: 0 })   // projection
db.electronics.find({ type: { $in: ["laptop", "smart phone"] } }).sort({ screen_size: -1 }).limit(5)
db.electronics.countDocuments({ type: "laptop" })

db.electronics.updateOne({ model: "X1" }, { $set: { price: 999 } })
db.electronics.updateMany({}, { $inc: { stock: 1 } })
db.electronics.deleteOne({ model: "X1" })

db.electronics.createIndex({ type: 1 })
db.electronics.getIndexes()
db.electronics.find({ type: "laptop" }).explain("executionStats")
```
Operators: `$eq $ne $gt $gte $lt $lte $in $nin $and $or $exists $regex`.

## Aggregation pipeline
```javascript
db.electronics.aggregate([
  { $match: { type: "smart phone" } },
  { $group: { _id: "$type", avg_screen: { $avg: "$screen_size" }, n: { $sum: 1 } } },
  { $sort: { n: -1 } },
  { $limit: 5 }
])
// join another collection
{ $lookup: { from: "brands", localField: "brand_id", foreignField: "_id", as: "brand" } }
```

## Import / export (Linux shell)
```bash
mongoimport -u root -p PASSWORD --authenticationDatabase admin \
  --db catalog --collection electronics --file catalog.json
mongoexport -u root -p PASSWORD --authenticationDatabase admin \
  --db catalog --collection electronics --type=csv \
  --fields _id,type,model --out electronics.csv
mongodump --db catalog --out backup/;  mongorestore backup/
```

## Cassandra (cqlsh)
```sql
CREATE KEYSPACE IF NOT EXISTS entertainment
  WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1};
DESCRIBE KEYSPACES; USE entertainment;

CREATE TABLE movies_by_rating (
  rating text,
  year   int,
  id     text,
  title  text,
  PRIMARY KEY ((rating), year, id)          -- partition key (rating), clustering year, id
) WITH CLUSTERING ORDER BY (year DESC, id ASC);

INSERT INTO movies_by_rating (rating, year, id, title) VALUES ('G', 2007, 'm1', 'Ratatouille');
SELECT * FROM movies_by_rating WHERE rating = 'G' AND year > 2000;
UPDATE movies_by_rating SET title = 'X' WHERE rating = 'G' AND year = 2007 AND id = 'm1';
DELETE FROM movies_by_rating WHERE rating = 'G' AND year = 2007 AND id = 'm1';

CREATE INDEX IF NOT EXISTS ON movies (rating);   -- secondary index (labs only)
COPY entertainment.movies (id, title, year, rating, director) FROM 'partial_data.csv' WITH HEADER = TRUE;
COPY entertainment.movies TO 'movies_out.csv' WITH HEADER = TRUE;
CONSISTENCY QUORUM;                               -- tunable consistency (cqlsh)
```
Rules: `WHERE` must include the full partition key; filter clustering columns in order; avoid `ALLOW FILTERING` in production.

## Cloudant (HTTP API with curl)
```bash
export URL="https://<account>.cloudantnosqldb.appdomain.cloud"
curl -X PUT  "$URL/movies" -u "$USER:$PASS"                               # create DB
curl -X POST "$URL/movies" -u "$USER:$PASS" -H "Content-Type: application/json" \
     -d '{"_id": "m1", "title": "Ratatouille", "year": 2007}'               # insert
curl "$URL/movies/m1" -u "$USER:$PASS"                                     # read (note _rev)
curl -X POST "$URL/movies/_index" -u "$USER:$PASS" -H "Content-Type: application/json" \
     -d '{"index": {"fields": ["year"]}, "name": "year-idx"}'              # index
curl -X POST "$URL/movies/_find" -u "$USER:$PASS" -H "Content-Type: application/json" \
     -d '{"selector": {"year": {"$gt": 2000}}, "fields": ["title", "year"]}'  # query
# couchimport / couchexport tools for bulk CSV
```

## Mongo vs Cassandra vs SQL — same query
| Task | SQL | MongoDB | Cassandra |
|---|---|---|---|
| Count rows | `SELECT COUNT(*) FROM t` | `db.t.countDocuments({})` | `SELECT COUNT(*) FROM t` (small tables only) |
| Filter | `WHERE year > 2000` | `{year: {$gt: 2000}}` | only on partition/clustering keys |
| Group | `GROUP BY` | `$group` stage | not supported — model a table per query |
