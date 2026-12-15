# Mule Integration Patterns

Runnable MuleSoft 4 reference implementations of enterprise integration patterns, built the API-led way. Each pattern lives in its own folder with a complete Mule project, mock backends, MUnit tests and a design diagram, so you can import it into Anypoint Studio and see the pattern work end to end.

This repo is the companion code for the integration patterns series on [integration-anywhere.com](https://integration-anywhere.com), written by Kishan Purohit, Senior Integration Architect.

## Patterns

| # | Pattern | Illustrative scenario | Folder | Status |
|---|---------|-----------------------|--------|--------|
| 1 | Scatter-Gather | A Customer 360 API combining CRM, orders and support data, with partial responses when an optional system fails | [`01-scatter-gather-customer-360`](01-scatter-gather-customer-360) | MUnit 4/4 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-scatter-gather/) |
| 2 | Publish-subscribe with guaranteed delivery | An order event delivered to billing, inventory and notifications over an Anypoint MQ exchange, with a dead-letter queue | [`02-pub-sub-guaranteed-delivery`](02-pub-sub-guaranteed-delivery) | MUnit 5/5 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-publish-subscribe-anypoint-mq/) |
| 3 | Idempotent receiver and safe retries | A payment webhook that is safe to deliver twice, with retries only for transient failures | [`03-idempotent-receiver`](03-idempotent-receiver) | MUnit 6/6 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-idempotent-receiver/) |
| 4 | Batch sync with a watermark | A scheduled sync of changed CRM customers into a warehouse table that resumes after failures | [`04-batch-sync-watermark`](04-batch-sync-watermark) | MUnit 3/3 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-batch-watermark-sync/) |
| 5 | Validation, content enricher and content-based router | Orders validated, enriched with the customer tier and routed to the right distribution centre | [`05-content-router-enricher`](05-content-router-enricher) | MUnit 5/5 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-content-based-router-enricher/) |
| 6 | Splitter, parallel split and aggregator | A bulk price update processed item by item in parallel, with one summary of successes and failures | [`06-splitter-aggregator`](06-splitter-aggregator) | MUnit 3/3 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-splitter-aggregator-parallel-foreach/) |
| 7 | Saga with compensation | Checkout across inventory, payment and shipping, undone in reverse order when a step fails | [`07-saga-compensation`](07-saga-compensation) | MUnit 3/3 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-saga-pattern-compensation/) |
| 8 | Cache-aside | Slow exchange-rate lookups cached per currency pair, with invalidation | [`08-cache-aside`](08-cache-aside) | MUnit 3/3 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-cache-scope-cache-aside/) |
| 9 | Async request-reply | Long-running report jobs accepted with 202, processed from a persistent queue, polled by status URL | [`09-async-request-reply`](09-async-request-reply) | MUnit 4/4 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-async-request-reply/) |
| 10 | Load balancing, circuit breaker and failover | Shipping rates that keep working when carriers slow down or fail | [`10-resilience-circuit-breaker`](10-resilience-circuit-breaker) | MUnit 4/4 passing (Mule 4.13.2) · [Blog post](https://integration-anywhere.com/mulesoft-circuit-breaker-failover/) |

The overview article, which maps each pattern to an API-led layer and a Mule component, will be linked here when it is published.

## What each pattern folder contains

- **Mule project** ready to import into Anypoint Studio
- **Mock backends** inside the project, so no external accounts or credentials are needed
- **MUnit tests** covering the happy path and the failure cases the article discusses
- **Postman collection** to call the API once it is running
- **Design diagram** and a short README with run steps

## Running a pattern

1. Clone the repo.
2. In Anypoint Studio, choose **File → Import → Anypoint Studio project from File System** and select the pattern folder.
3. Run the project and call it with the Postman collection in that folder.
4. Run the MUnit tests from the `src/test/munit` folder.

Each pattern's README lists the exact Mule runtime and Java versions it was tested with.

## About the scenarios

The scenarios are illustrative. They are modelled on common enterprise integration problems, but they do not describe any specific client, and the data is synthetic.

## Feedback

Found a problem or have a pattern you'd like covered? Open an issue. For one-to-one mentoring or a design review, see [Work with me](https://integration-anywhere.com/work-with-me/).

## Licence

MIT. See [LICENSE](LICENSE).
