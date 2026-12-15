# 01 · Scatter-Gather: Customer 360 API

A process API that builds a single customer view by calling three systems at the same time and merging the answers.

```
GET /api/customers/{customerId}/360
```

| Route | System | Required? | On failure |
|---|---|---|---|
| 0 | CRM (profile) | Yes | Whole request fails: 404 if the customer doesn't exist, 502 otherwise |
| 1 | Orders | No | Section returned as `{"status": "unavailable"}`, `partial: true` |
| 2 | Support tickets | No | Same as orders |

![Customer 360 design: scatter-gather calls CRM, orders and support in parallel; optional routes fall back on error; results merge in DataWeave](https://integration-anywhere.com/wp-content/uploads/2026/12/mulesoft-scatter-gather-customer-360-design.webp)

The scenario is illustrative. The three "systems" are mock flows inside the same app (`mock-backends.xml`), so the project runs with nothing else installed.

## What the project shows

- **Parallel calls.** `scatter-gather` runs the three routes at once, so the response takes about as long as the slowest call, not the sum of all three.
- **Required vs optional routes.** The optional routes are wrapped in `try` with `on-error-continue`, so their failure becomes data instead of an error. A failure in the required route makes Scatter-Gather throw `MULE:COMPOSITE_ROUTING`.
- **Reading a composite error.** The flow error handler looks at `error.errorMessage.payload.failures["0"]` to tell a missing customer (404) from an outage (502).
- **Two layers of timeout.** Each HTTP request has its own `responseTimeout`, set lower than the Scatter-Gather `timeout`. A slow backend then fails inside its own route, where the `try` scope can catch it. If the scope-level timeout fired first, the whole request would fail.
- **Merging by route index.** The Scatter-Gather result is keyed `"0"`, `"1"`, `"2"`. The merge lives in `src/main/resources/dwl/merge-customer-360.dwl`.

## Project layout

```
src/main/mule/customer-360.xml        Global configs and the Customer 360 flow
src/main/mule/mock-backends.xml       Mock CRM, orders and support APIs
src/main/resources/config.yaml        Ports, base paths and timeouts
src/main/resources/dwl/merge-customer-360.dwl
src/test/munit/customer-360-test-suite.xml
```

## Requirements

- Anypoint Studio 7.x with Mule runtime 4.13 or later
- Java 17
- Maven 3.9 if you run the tests from the command line

## Run it

1. In Studio: **File → Import → Anypoint Studio → Anypoint Studio project from File System**, and pick this folder.
2. Run the project. It listens on port 8081 (change `http.port` in `config.yaml` if that port is taken).
3. Try the four test customers:

```bash
# Everything works
curl -s http://localhost:8081/api/customers/C1001/360

# Orders backend is slow (4 s against a 1.5 s timeout): partial response
curl -s http://localhost:8081/api/customers/C2002/360

# Support backend returns 503: partial response
curl -s http://localhost:8081/api/customers/C3003/360

# CRM has no such customer: 404
curl -s -i http://localhost:8081/api/customers/C404/360
```

Expected response for `C1001` (abridged):

```json
{
  "customerId": "C1001",
  "profile": { "name": "Asha Verma", "email": "asha.verma@example.com", "tier": "GOLD", "customerSince": "2019-04-12" },
  "orders": { "count": 4, "lifetimeValue": 22746.5, "currency": "INR", "recent": [ { "orderId": "SO-89004", "...": "..." } ] },
  "support": { "openTickets": 2, "tickets": [ "..." ] },
  "partial": false
}
```

## Tests

```bash
mvn clean test
```

The MUnit suite covers the four cases above. It calls the real HTTP requests against the mock flows, so it also checks the timeout and error mapping, not only the DataWeave.

## Using it with real systems

Change the `crm`, `orders` and `support` blocks in `config.yaml` to point at your system APIs, remove `mock-backends.xml`, and add authentication to the three `http:request-config` elements. Put credentials in secure properties, never in `config.yaml`.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Scatter-Gather in MuleSoft: Building a Customer 360 API](https://integration-anywhere.com/mulesoft-scatter-gather/).
