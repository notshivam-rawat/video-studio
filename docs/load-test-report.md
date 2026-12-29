# 50-user load test — measured comparison

## Method and environment
Three separate disposable-fictional Compose projects (baseline, after, balanced), each with fresh named volumes and 50 synthetic accounts. Each of 50 k6 virtual users makes an authenticated CSRF GET followed by one POST /api/generate, using a unique idempotency key. Each phase uses the same tagged image and 30-second simulated job duration; only worker listener concurrency changes (1, 3, then 2). The normal demo services were stopped during the experiment. The job count and RabbitMQ state were read at the target 65-second mark, with actual elapsed time captured; the 3-consumer run reached the snapshot at 74 seconds due to scheduling overhead. The queues are observed snapshots, not full drain-completion tests. No customer data or external load targets were used.

Host: AMD Ryzen 5 PRO 3500U (4 cores, 8 logical processors), Microsoft Windows 11 Pro 10.0.26300, 6022 MB visible physical RAM, Docker Engine 29.10.2, Docker Compose v5.8.1, Java 21 container, PostgreSQL 17, RabbitMQ 4, k6 0.57.0. Same application image digest sha256:e9a51b210f46055cf45afcf556a13d7a8cf6b785471db988a3ae5def095b19ec. Background host conditions were not instrumented; this is a limited single-machine experiment, not a controlled production performance claim.

## Actual results
| Metric | Baseline: 1 consumer | After: 3 consumers | Additional: 2 consumers |
|---|---:|---:|---:|
| Users / accepted jobs | 50 / 50 | 50 / 50 | 50 / 50 |
| HTTP request failures (GET + POST) | 0 / 100 | 0 / 100 | 0 / 100 |
| Generate p95 (POST only) | 5.006 s | 17.100 s | 11.592 s |
| Generate mean (POST only) | 4.524 s | 16.760 s | 11.200 s |
| Total HTTP request throughput | 9.065/s | 2.254/s | 4.211/s |
| Job submission iterations/s | 4.532 | 1.127 | 2.105 |
| Actual queue observation elapsed | 65 s | 74 s | 65 s |
| DB queued / running / succeeded | 48 / 1 / 1 | 44 / 3 / 3 | 46 / 2 / 2 |
| RabbitMQ messages ready / unacked | 48 / 1 | 41 / 3 | 46 / 2 |
| RabbitMQ consumers | 1 | 3 | 2 |

Every phase accepted all jobs, with no HTTP failures. The queue decouples job execution, but the POST latency is still too high under this burst on this resource-limited host. The first visible constraint was job backlog: with a single consumer and a 30-second task, only one job completed in the first measured interval. Increasing concurrency increased completed and running jobs in the snapshot, but also correlated with worse API acceptance latency and lower request throughput. The 3-consumer snapshot is 9 seconds later than planned, so its drain comparison is approximate. The 2-consumer trial is a same-elapsed-time comparison: two jobs succeeded vs. one, with p95 rising from 5.006s to 11.592s.

**Decision:** retain one consumer as the default for this 6 GB laptop because it had the best measured interaction latency. For a production-scale system, scale workers separately from API/database, add capacity, measure authentication/DB CPU and pool wait using profiling and Prometheus, and repeat controlled tests until both acceptance latency and backlog meet SLOs. Do not claim 3 workers are unconditionally faster. BCrypt authentication and shared resource contention are plausible contributors, but no CPU profiler or independent host was used, so exact causation is not proven.

## Evidence and reproduction
- [Baseline raw k6 summary](../evidence/load/baseline-summary.json), [console output](../evidence/load/baseline-k6.txt), [DB and RabbitMQ snapshot](../evidence/load/baseline-queue.txt)
- [Three-consumer summary](../evidence/load/after-summary.json), [console output](../evidence/load/after-k6.txt), [queue snapshot](../evidence/load/after-queue.txt)
- [Two-consumer summary](../evidence/load/balanced-summary.json), [console output](../evidence/load/balanced-k6.txt), [queue snapshot](../evidence/load/balanced-queue.txt)
- [Runner](../scripts/load-test.ps1), [k6 script](../load/generate.js), [fictional seed](../load/seed.sql)
- Test stacks stopped after evidence collection. Their fictional volumes were preserved rather than deleting data. No claim is made that all 50 videos finished in 65 seconds.
