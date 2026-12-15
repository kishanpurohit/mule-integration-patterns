# 05 · Validation, content enricher and content-based router: order fulfilment

`POST /orders/fulfil` validates an order, adds the customer's tier from the customer API, and sends the order to the right distribution centre.

| Step | Pattern | Mule 4 component |
|---|---|---|
| Reject orders with no `orderId`/`customerId` or a bad email | Validation (message filter) | Validation module: `is-not-blank-string`, `is-email` |
| Fetch the customer tier without losing the order | Content enricher | `http:request` with `target="customer"` |
| India → `india-dc`, EU countries → `eu-dc`, everyone else → `global-dc`; GOLD customers flagged priority | Content-based router | `choice` |

The scenario is illustrative; the customer API and distribution centres are mock flows in `mock-backends.xml`.

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8085.

```bash
curl -s -X POST http://localhost:8085/orders/fulfil -H 'Content-Type: application/json' \
  -d '{"orderId":"SO-5001","customerId":"C100G","email":"asha.verma@example.com","shipTo":{"country":"IN"},"items":[{"sku":"KB-01","qty":1}]}'
# {"orderId":"SO-5001","routedTo":"india-dc","priority":true,"customerTier":"GOLD","dcReference":"INDIA-DC-..."}
```

Customer IDs ending in `G` are GOLD; `C404` doesn't exist (404). EU countries are listed in `config.yaml`.

## Tests

`mvn clean test` runs five MUnit tests: India + GOLD, Germany, another country, invalid email (400) and unknown customer (404).

## Notes

- **Validate first.** Bad input is rejected before any backend is called.
- **Enrich into a variable.** `target` keeps the original payload intact; Mule 4 has no separate enricher component.
- **Keep routing rules readable.** If a `choice` grows to many branches, move the rules into configuration or a lookup table.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Content Enricher and Content-Based Router in MuleSoft (with Validation)](https://integration-anywhere.com/mulesoft-content-based-router-enricher/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
