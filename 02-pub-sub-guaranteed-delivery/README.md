# 02 · Publish-subscribe with guaranteed delivery: order events

An order API publishes one `order.placed` event. Billing, inventory and notifications each get their own copy, process it at their own pace, and a message that keeps failing ends up in a dead-letter queue instead of disappearing.

```
POST /orders  →  order-events (exchange)  →  billing-q        → billing consumer
                                           →  inventory-q      → inventory consumer
                                           →  notifications-q  → notifications consumer
                                                   ↓ after N failed deliveries
                                              order-events-dlq → dead-letter monitor
```

The scenario is illustrative. The three consumers live in this one project so it's easy to run; in production each would usually be a separate app owned by its own team.

## What the project shows

- **Fan-out without coupling.** The order API publishes to an Anypoint MQ **exchange**. The exchange copies the message into every bound queue. Adding a fourth consumer means binding a new queue, with no change to the publisher.
- **No false "OK".** The API answers 202 only after `anypoint-mq:publish` succeeds. If the broker can't take the message, the caller gets 503 and retries.
- **Redelivery on failure.** Subscribers use the default AUTO acknowledgement mode: a flow that completes acknowledges the message; a flow that ends in a propagated error does not, so the message returns to the queue. The notifications consumer uses `on-error-propagate` on purpose. `on-error-continue` there would acknowledge the message and lose it.
- **Dead-letter queue.** After the queue's "delivery attempts before reroute" limit, Anypoint MQ moves the message to the DLQ, where a monitor flow logs it for follow-up.
- **A message ID per event.** The publisher sets `messageId` to the event ID, so consumers can de-duplicate the redeliveries that at-least-once delivery brings (see [pattern 03](../03-idempotent-receiver)).

## Set up Anypoint MQ

You need an Anypoint Platform account with access to Anypoint MQ. In **Anypoint Platform → MQ**, in the region you'll use:

1. Create a standard queue `order-events-dlq`.
2. Create standard queues `billing-q`, `inventory-q` and `notifications-q`. For each, turn on **Assign a dead letter queue**, choose `order-events-dlq`, and set **delivery attempts before reroute** (for example 3).
3. Create a message exchange `order-events` and bind the three queues to it (not the DLQ).
4. Under **Client Apps**, create a client app and note its client ID and secret.

The DLQ must be the same queue type, in the same region and environment as the queues it serves.

## Run it

Requirements: Anypoint Studio 7.x with Mule 4.13 or later, Java 17. The Anypoint MQ connector downloads from Exchange, so Studio needs to be signed in to your Anypoint account.

1. Import this folder into Studio.
2. In **Run Configurations → Arguments**, pass your values (never put them in `config.yaml`):

```
-Dmq.orgId=<org id> -Dmq.envId=<environment id> -Dmq.clientId=<client id> -Dmq.clientSecret=<client secret>
```

   If your queues aren't in `us-east-1`, also pass `-Dmq.region=mq-<region>`.

3. Run the app (port 8084) and place an order:

```bash
curl -s -X POST http://localhost:8084/orders -H 'Content-Type: application/json' \
  -d '{"orderId":"SO-2001","total":5498.00,"customer":{"name":"Asha Verma","email":"asha.verma@example.com"},"items":[{"sku":"KB-01","qty":1},{"sku":"MS-02","qty":2}]}'
# {"status":"accepted","orderId":"SO-2001","eventId":"..."}
```

   All three consumers log the order.

4. Place an order with no customer email. Billing and inventory process it; notifications fails, the message is redelivered, and after the configured attempts it appears in `order-events-dlq` and the monitor logs it.

## Tests

```bash
mvn clean test
```

The MUnit suite runs without an Anypoint MQ account: the publish operation is mocked and the consumer flows are called directly. It checks that a valid order is published exactly once to the exchange, that an invalid order never reaches the broker, that a broker failure returns 503, and that the notifications consumer propagates its error so the message isn't acknowledged.

## Before production

- **Make consumers idempotent.** Standard queues deliver at least once, so the same message can arrive twice.
- **Watch the DLQ.** Alert when it isn't empty, and have a way to replay messages once the cause is fixed.
- **Separate permanent from transient failures.** A message with no email will never succeed; you could park it straight away instead of spending every delivery attempt on it.
- **Publishing after a database write.** If the API also writes to a database, a crash between the write and the publish loses the event. The transactional outbox pattern (write the event to an outbox table in the same transaction, publish from there) closes that gap.
- **Keep credentials in secure properties** or your platform's secret store.

## Read the full write-up

The design reasoning and diagrams are on [integration-anywhere.com](https://integration-anywhere.com/mulesoft-integration-patterns/).
