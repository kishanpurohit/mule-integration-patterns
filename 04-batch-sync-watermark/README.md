# 04 · Batch sync with a watermark: CRM to warehouse

A scheduled job that copies only the CRM customers changed since the last successful run into a data warehouse table, and picks up where it left off after a failure or a restart.

The scenario is illustrative. Both "systems" are tables in one in-memory H2 database (`CRM_CUSTOMERS` and `DW_CUSTOMERS`), so the project runs with nothing else installed.

## How it works

1. **Read the watermark.** `lastSyncedAt` in a persistent Object Store holds the newest `UPDATED_AT` copied so far. The first run starts from `1970-01-01 00:00:00`.
2. **Select only what changed.** `WHERE UPDATED_AT > :watermark ORDER BY UPDATED_AT`.
3. **Remember where this run will end.** The newest `UPDATED_AT` in the result is saved as `pendingWatermark`.
4. **Upsert in a Batch Job.** Each record is merged into the warehouse by ID. `maxFailedRecords="-1"` lets the job finish even if some records fail, so one bad row doesn't stop the rest.
5. **Move the watermark only on a clean run.** In On Complete, if `failedRecords == 0`, `lastSyncedAt` becomes `pendingWatermark`. If anything failed, the watermark stays put and the next run reads those rows again. Because the upsert is idempotent, re-reading rows that already succeeded is harmless.

Mule 4 has no `watermark` element (it was a Mule 3 feature). The Object Store gives you the same result with the update rule in plain sight.

## Project layout

```
src/main/mule/customer-sync.xml     Global config, watermark store and the sync flow
src/main/mule/demo-endpoints.xml    HTTP helpers to reset, change data and inspect
src/main/resources/sql/reset.sql    Creates the two tables and 5 sample customers
src/main/resources/config.yaml      Schedule, initial watermark, block size
src/test/munit/customer-sync-test-suite.xml
```

## Run it

Requirements: Anypoint Studio 7.x with Mule 4.13 or later, Java 17.

```bash
# 1. Create the tables and sample data
curl -s -X POST http://localhost:8083/demo/reset

# 2. Run the sync now (otherwise the scheduler runs it every 5 minutes)
curl -s -X POST http://localhost:8083/demo/sync
curl -s http://localhost:8083/demo/status      # 5 rows, watermark 2025-11-05 09:30:00

# 3. Change one customer in the CRM and sync again: only that row is read
curl -s -X POST http://localhost:8083/demo/customers/C1003/tier/PLATINUM
curl -s -X POST http://localhost:8083/demo/sync
curl -s http://localhost:8083/demo/status      # C1003 is PLATINUM, watermark moved

# 4. Add a row the warehouse refuses (no email) and sync: the watermark holds
curl -s -X POST http://localhost:8083/demo/bad-record
curl -s -X POST http://localhost:8083/demo/sync
curl -s http://localhost:8083/demo/status      # watermark unchanged
```

## Tests

```bash
mvn clean test
```

Three MUnit tests: the first run copies everything, the second copies only the change, and a failed record keeps the watermark where it was. The Batch Job runs asynchronously, so each test waits for On Complete by polling the Object Store.

## Before production

- **One bad record stalls the watermark.** With this all-or-nothing rule, a record that always fails keeps the watermark from moving, and every run re-reads everything after it. For large tables, add a step with `acceptPolicy="ONLY_FAILURES"` that parks failed records in an error table, and alert on it.
- **Equal timestamps at the boundary.** If two rows share the same `UPDATED_AT` and one is committed after the run reads the other, `>` can skip it. Use `>=` with the idempotent upsert, or a database change sequence if the source has one.
- **Overlapping runs.** The Batch Job keeps running after the flow returns, so a short schedule can start a second run before the first finishes. Keep the interval longer than a typical run, or guard with a lock.
- **Bulk writes.** For large volumes, collect records with a Batch Aggregator and write them in bulk instead of one statement per record.
- **Different databases.** The source and target here share one H2 database; in real use, give each its own `db:config`.

The SQL uses H2 syntax (`MERGE ... KEY (ID)`). For Oracle, SQL Server or PostgreSQL, swap in that database's upsert syntax.

## Read the full write-up

The design reasoning and diagrams are on [integration-anywhere.com](https://integration-anywhere.com/mulesoft-integration-patterns/).
