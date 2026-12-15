# 06 · Splitter, parallel split and aggregator: bulk price update

`POST /prices/bulk` takes a list of price changes, sends each one to the pricing system, and returns one summary: how many were updated and which failed, with the reason.

| Endpoint | How items are processed |
|---|---|
| `POST /prices/bulk` | `parallel-foreach`, up to `maxConcurrency` (4) at a time |
| `POST /prices/bulk-sequential` | `foreach`, one at a time, results collected in a variable |

Each item handles its own errors inside a `try`, so one bad SKU doesn't fail the batch. The summary step reads the results from either mode.

The scenario is illustrative; the pricing system is a mock flow that takes 200 ms per item.

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8086.

```bash
curl -s -X POST http://localhost:8086/prices/bulk -H 'Content-Type: application/json' \
  -d '{"items":[{"sku":"SKU-1","price":499},{"sku":"SKU-2","price":0},{"sku":"UNKNOWN-9","price":10}]}'
# {"mode":"parallel","total":3,"updated":1,"failed":[{"sku":"SKU-2","status":"failed","reason":"APP:INVALID_PRICE"}, ...],"durationMs":...}
```

Send 20 items to both endpoints and compare `durationMs`.

## Tests

`mvn clean test` runs three MUnit tests: all items succeed, partial failures are reported per item, and sequential mode gives the same result.

## Notes

- **Parallel For Each keeps every result in memory** until all items finish. For thousands of records, use a Batch Job instead (see pattern 04).
- **`maxConcurrency` protects the backend.** Without it, every item is sent at once.
- **Aggregating across separate messages** (for example, "collect orders for 5 minutes, then send one file") is a different job: use the Aggregators module from Exchange.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Splitter and Aggregator in MuleSoft: Parallel For Each Done Right](https://integration-anywhere.com/mulesoft-splitter-aggregator-parallel-foreach/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
