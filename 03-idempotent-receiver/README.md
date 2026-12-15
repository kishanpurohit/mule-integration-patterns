# 03 · Idempotent receiver and safe retries: a payment webhook

A payment webhook that gives the same result whether the provider delivers an event once or five times.

```
POST /webhooks/payments
```

Payment providers deliver webhooks **at least once** and retry whenever they don't get a 2xx answer in time. So the same `payment.succeeded` event can arrive twice, sometimes seconds apart, sometimes while the first delivery is still being processed. Without protection, each delivery posts another entry to the ledger.

The scenario is illustrative. The ledger is a mock flow inside the same app (`mock-ledger.xml`), so the project runs with nothing else installed.

## How it works

1. **Claim the event.** `os:store` with `failIfPresent="true"` writes `{status: "PROCESSING"}` under the event ID. If the key already exists, the store throws `OS:KEY_ALREADY_EXISTS` and the flow answers without touching the ledger.
2. **Call the ledger with safe retries.** The call sits inside `until-successful`, so a 503 or a timeout is retried at a fixed interval. A 400 is caught inside the scope and not retried, because the same data will be rejected again. The event ID goes to the ledger as an `Idempotency-Key` header, so a retry after a timeout (where the first call may have succeeded) doesn't create a second entry.
3. **Record the outcome.** The event is marked `DONE` (or `REJECTED`) in the Object Store.
4. **Release the claim on outage.** If every retry fails, the claim is removed and the provider gets a 503, so its own retry later can process the event.

| Situation | HTTP answer | What happens |
|---|---|---|
| New event | 200 `processed` | Ledger entry created, event marked DONE |
| Same event again, already finished | 200 `duplicate` | Nothing; the provider stops retrying |
| Same event while the first is still running | 409 `in_progress` | The provider retries later |
| Ledger returns 503 a few times | 200 `processed` | Retried at a fixed interval until it works |
| Ledger down for longer than the retries | 503 `retry_later` | Claim released; the provider retries later |
| Ledger rejects the data (400) | 200 `rejected` | Not retried; logged for manual review |
| No `eventId` | 400 `invalid` | Nothing stored |

### Why not just Idempotent Message Validator?

`idempotent-message-validator` is the quickest way to drop duplicates, and it's fine when a failure can simply be dropped. But it records the ID when the message passes the validator. If a later step fails, the ID stays recorded, so the provider's retry is rejected as a duplicate and the payment never reaches the ledger. Claiming the ID yourself with `os:store` lets you release it when processing fails.

## Project layout

```
src/main/mule/payment-webhook.xml   Global config, Object Store and the webhook flow
src/main/mule/mock-ledger.xml       Mock ledger API (honours Idempotency-Key)
src/main/resources/config.yaml      Port, TTL, retry count and interval
src/test/munit/payment-webhook-test-suite.xml
```

## Run it

Requirements: Anypoint Studio 7.x with Mule 4.13 or later, Java 17.

1. Import this folder into Studio and run it. It listens on port 8082.
2. Send an event twice:

```bash
curl -s -X POST http://localhost:8082/webhooks/payments \
  -H 'Content-Type: application/json' \
  -d '{"eventId":"EVT-1001","type":"payment.succeeded","paymentId":"PAY-1001","orderId":"SO-1001","amount":4599.00,"currency":"INR"}'
# {"status":"processed","eventId":"EVT-1001","ledgerEntryId":"LE-..."}

# Same request again
# {"status":"duplicate","eventId":"EVT-1001","originalStatus":"DONE"}
```

3. Try the other paths by changing `paymentId` and `amount`:
   - `"paymentId":"FLAKY-1"`: the ledger fails twice, then succeeds.
   - `"paymentId":"DOWN-1"`: the ledger never recovers, so the answer is 503.
   - `"amount":0`: the ledger answers 400, so the event is rejected without retries.

Use a new `eventId` for each try; the store remembers processed events for 7 days, even across restarts.

## Tests

```bash
mvn clean test
```

Six MUnit tests cover the table above. They make the real HTTP calls to the mock ledger, so the retries and the Idempotency-Key handling are exercised too.

## Before production

- **Object Store is not a lock.** Two deliveries arriving at exactly the same moment on different workers can, in rare cases, both pass the claim. Keep the downstream `Idempotency-Key` (or a unique constraint in the ledger database) as the final guard.
- **Set the TTL from the provider's retry window.** If the provider retries for 3 days, remembering IDs for 1 day isn't enough.
- **Verify the webhook signature** before claiming the event, so an attacker can't fill your store with fake IDs.
- **Alert on `REJECTED`.** A rejected payment needs a person to look at it.

## Read the full write-up

The design reasoning and diagrams are on [integration-anywhere.com](https://integration-anywhere.com/mulesoft-integration-patterns/).
