# 10 · Load balancing, circuit breaker and failover: shipping rates

`GET /rates?weightKg=2&to=IN` returns a shipping rate even when carriers misbehave.

| Layer | Pattern | Mule 4 component |
|---|---|---|
| Spread calls across the primary carrier's two nodes | Load balancing | `round-robin` |
| Stop calling the primary after 3 failures in a row; try again after a cooldown | Circuit breaker | Object Store + `choice` + `try` (no built-in component for HTTP) |
| Primary, then the secondary carrier, then a static rate card flagged `estimated: true` | Failover | `first-successful` |

The circuit breaker states are CLOSED (calls go through, failures counted), OPEN (calls fail at once with `APP:CIRCUIT_OPEN`, so First Successful moves straight to the secondary), and a trial call after the cooldown that closes or reopens the circuit.

The scenario is illustrative; carriers are mock flows you can switch up and down.

## Run it

Anypoint Studio 7.x, Mule 4.13+, Java 17. Port 8090.

```bash
curl -s "http://localhost:8090/rates?weightKg=2&to=IN"            # primary, node A
curl -s "http://localhost:8090/rates?weightKg=2&to=IN"            # primary, node B

curl -s -X POST http://localhost:8090/mock/mode/primary/down
for i in 1 2 3 4; do curl -s "http://localhost:8090/rates?weightKg=2&to=IN"; echo; done   # secondary
curl -s http://localhost:8090/ops/breaker                         # {"state":"OPEN",...}

curl -s -X POST http://localhost:8090/mock/mode/primary/up
sleep 4; curl -s "http://localhost:8090/rates?weightKg=2&to=IN"   # primary again, circuit CLOSED
```

## Tests

`mvn clean test` runs four MUnit tests: nodes alternate, the circuit opens and the primary stops being called, everything down returns an estimate, and the circuit closes once the primary recovers.

## Notes

- **The breaker state lives in one worker's Object Store.** With several workers, each keeps its own view unless you use a shared store. For queue consumers, the Anypoint MQ subscriber has a built-in circuit breaker (see pattern 02).
- **Tune per dependency.** Threshold and cooldown depend on how the backend fails and recovers. The 3-second cooldown here is short so the demo and tests run quickly.
- **Say when an answer is degraded.** The fallback rate is marked `estimated`, so the caller can show it differently.

## Read the full write-up

The design reasoning, diagrams and trade-offs are in [Circuit Breaker, Failover and Load Balancing in MuleSoft](https://integration-anywhere.com/mulesoft-circuit-breaker-failover/). It is part of the [MuleSoft integration patterns series](https://integration-anywhere.com/mulesoft-integration-patterns/).
