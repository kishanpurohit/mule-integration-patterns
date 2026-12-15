# 07 · Saga with compensation: checkout across three services

`POST /checkout` reserves stock, charges the customer and books a shipment. These are three services with three databases and no shared transaction. If a step fails, the flow undoes the steps that already succeeded, in reverse order.

| Failure | What gets undone |
|---|---|
| Payment declined | Stock reservation released |
| Shipping refused | Payment refunded, then stock released |

Each successful step stores what it created (`reservationId`, `paymentId`). The flow's error handler checks those and calls the matching undo operation. Undo calls are retried; if one still fails, it's recorded in `compensation_failures_store` for a person to finish.

The scenario is illustrative; the three services are mock flows in `mock-services.xml`.

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8087.

```bash
# Success
curl -s -X POST http://localhost:8087/checkout -H 'Content-Type: application/json' \
  -d '{"orderId":"SO-7001","sku":"KB-01","qty":1,"amount":4599,"address":{"country":"IN"}}'

# Payment declined (amount over 50000): stock released
curl -s -X POST http://localhost:8087/checkout -H 'Content-Type: application/json' \
  -d '{"orderId":"SO-7002","sku":"TV-55","qty":1,"amount":89999,"address":{"country":"IN"}}'

# Shipping refused (country XX): payment refunded and stock released
curl -s -X POST http://localhost:8087/checkout -H 'Content-Type: application/json' \
  -d '{"orderId":"SO-7003","sku":"KB-01","qty":1,"amount":4599,"address":{"country":"XX"}}'
```

## Tests

`mvn clean test` runs three MUnit tests and checks the mock services' state after each: nothing undone on success, stock released after a declined payment, refund plus release after a shipping failure.

## Notes

- **Compensation is not rollback.** A refund is a new transaction the customer can see. Design undo operations with the business.
- **Undo operations must be idempotent** because they are retried.
- **Crash in the middle.** This orchestrator keeps its progress in memory. For long sagas, persist each step (the saga log) and resume or compensate on restart.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Saga Pattern in MuleSoft: Compensating Transactions Without XA](https://integration-anywhere.com/mulesoft-saga-pattern-compensation/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
