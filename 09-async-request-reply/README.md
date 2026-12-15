# 09 · Async request-reply and request-reply over a queue: report jobs

Some work takes minutes. Holding an HTTP connection open that long fails at the first proxy timeout. This project accepts the request, does the work in the background and lets the caller check back.

| Endpoint | What happens |
|---|---|
| `POST /reports` | Stores the job as PENDING, publishes it to a **persistent** VM queue, answers **202 Accepted** with a `Location` header and a job ID |
| `GET /reports/{jobId}` | Returns PENDING, RUNNING, DONE (with the result) or FAILED; adds `Retry-After` while the job is still running |
| `POST /reports/quick` | For small reports: `vm:publish-consume` sends the request to a worker flow and waits for its answer in the same HTTP call; on timeout, answers 504 and points to the async endpoint |

A worker flow (`vm:listener` on `report-jobs`) picks jobs off the queue and records progress in an Object Store.

The scenario is illustrative; the "report" is generated data with a configurable delay (`simulateMs`).

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8089.

```bash
curl -s -i -X POST http://localhost:8089/reports -H 'Content-Type: application/json' \
  -d '{"type":"sales","rows":5,"simulateMs":5000}'
# 202 Accepted, Location: /reports/<jobId>

curl -s http://localhost:8089/reports/<jobId>    # PENDING or RUNNING, then DONE with rows

curl -s -X POST http://localhost:8089/reports/quick -H 'Content-Type: application/json' \
  -d '{"type":"stock","rows":3,"simulateMs":100}'
# answered directly
```

## Tests

`mvn clean test` runs four MUnit tests: submit and poll until DONE, unknown job (404), the quick synchronous path, and an invalid report type (400).

## Notes

- **The `async` scope is not a substitute.** It runs work on another thread but persists nothing; a restart loses the job. The persistent VM queue doesn't.
- **VM queues connect flows within one app** (or apps sharing a domain). To hand work to a separate app, or survive the loss of a whole worker, use Anypoint MQ or JMS (see pattern 02).
- **Clean up.** Finished jobs expire from the Object Store after `retentionHours`.
- **Webhooks are an alternative to polling** when the caller can receive a callback.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Async Request-Reply in MuleSoft: 202 Accepted, Queues and Polling](https://integration-anywhere.com/mulesoft-async-request-reply/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
