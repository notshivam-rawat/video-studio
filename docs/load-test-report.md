# 50-user load test

## Method

Three separate local Compose stacks, each with 50 fictional accounts and fresh named volumes, used the same application image (release-2). Each k6 virtual user requested CSRF then submitted one job with a unique idempotency key. Only worker concurrency was changed: 1, 3 and 2 consumers. The main demo was stopped to avoid interfering with the experiment. Jobs take 30 seconds to simulate.

Test machine: Ryzen 5 PRO 3500U, Windows 11, approximately 6 GB RAM, Docker and k6 0.57.0. The 3-consumer snapshot was 74 seconds rather than 65 because of scheduling overhead. Background host conditions were not controlled.

## Measured results

| Metric | 1 consumer (baseline) | 3 consumers (after) | 2 consumers (extra) |
|---|---:|---:|---:|
| Users / accepted jobs | 50 / 50 | 50 / 50 | 50 / 50 |
| HTTP failures (GET + POST) | 0 / 100 | 0 / 100 | 0 / 100 |
| Generate POST p95 | 5.006 s | 17.100 s | 11.592 s |
| Generate POST mean | 4.524 s | 16.760 s | 11.200 s |
| Total HTTP requests/s | 9.065 | 2.254 | 4.211 |
| Job submissions/s | 4.532 | 1.127 | 2.105 |
| Queue snapshot time | 65 s | 74 s | 65 s |
| DB queued / running / succeeded | 48 / 1 / 1 | 44 / 3 / 3 | 46 / 2 / 2 |
| RabbitMQ ready / unacked | 48 / 1 | 41 / 3 | 46 / 2 |

![Actual measured comparison](load-test-comparison.svg)

All 150 jobs were accepted, with zero failures across 300 HTTP requests. More consumers completed more jobs in the observed snapshots, but acceptance latency got worse. The three-consumer snapshot was nine seconds later, so it is not an exact equal-time comparison. Two consumers completed two jobs vs one at 65s, with worse p95.

The queue was the first visible constraint; the low-memory laptop also had shared resource contention, so I would keep one worker by default on this machine. Scale workers separately and profile API/DB bottlenecks before choosing production capacity. The results measure submission and queue snapshots, not completion of all 50 jobs. Release-3 used identical app code on a changed runtime and was functionally retested, not performance-tested.

## Evidence

| Trial | Raw k6 summary | DB/queue snapshot |
|---|---|---|
| Baseline | [JSON](../evidence/load/baseline-summary.json) | [Text](../evidence/load/baseline-queue.txt) |
| Three workers | [JSON](../evidence/load/after-summary.json) | [Text](../evidence/load/after-queue.txt) |
| Two workers | [JSON](../evidence/load/balanced-summary.json) | [Text](../evidence/load/balanced-queue.txt) |

Reproduce using the [runner](../scripts/load-test.ps1), [k6 test](../load/generate.js) and [isolated test instructions](../load/README.md). Only run against the local fictional load-test stacks. Test stacks were stopped and their volumes preserved.
