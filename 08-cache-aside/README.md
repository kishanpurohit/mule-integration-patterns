# 08 · Cache-aside: exchange rates

`GET /fx/{base}/{quote}` returns an exchange rate from a slow provider (800 ms in the mock). The first request for a pair calls the provider; later requests within 5 minutes come from the cache.

- **Cache scope** (`ee:cache`) wraps the provider call and the response mapping.
- **Caching strategy** (`ee:object-store-caching-strategy`) sets the key to the currency pair (`USD-INR`), so `/fx/usd/inr` and `/fx/USD/INR` share an entry, and uses an Object Store with a 300-second TTL and a size limit.
- **Invalidation:** `DELETE /fx/cache/{base}/{quote}` drops one pair (`ee:invalidate-key`); `DELETE /fx/cache` drops everything (`ee:invalidate-cache`).

The scenario is illustrative; the provider is a mock flow that counts its calls, so you can see the cache working.

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8088.

```bash
time curl -s http://localhost:8088/fx/USD/INR   # ~0.8 s, from the provider
time curl -s http://localhost:8088/fx/usd/inr   # fast, same asOf: from the cache
curl -s -X DELETE http://localhost:8088/fx/cache/USD/INR
time curl -s http://localhost:8088/fx/USD/INR   # ~0.8 s again
```

Known pairs: USD-INR, EUR-INR, GBP-INR. Anything else returns 404 and isn't cached.

## Tests

`mvn clean test` runs three MUnit tests: a repeat call doesn't reach the provider, invalidation forces a fresh call, and an unknown pair returns 404.

## Notes

- **The Cache scope only caches repeatable streams**, which is Mule's default.
- **The default strategy keeps entries in memory on each worker.** This project configures its own Object Store strategy to control TTL and size. In a cluster or on CloudHub with several workers, choose a persistent or shared store if every worker should see the same entries.
- **Pick the TTL with the business.** It's the longest time a caller may see an old rate.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Cache-Aside in MuleSoft: Using the Cache Scope Properly](https://integration-anywhere.com/mulesoft-cache-scope-cache-aside/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
