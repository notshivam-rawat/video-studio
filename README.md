# Video Studio

A small Java Spring Boot project that simulates video generation locally using PostgreSQL, RabbitMQ and a separate worker. The job takes about 30 seconds to simulate. No paid AI services or real users are involved.

## Running the project

Requirements: Git, Docker Desktop with Compose, and Java 21 for local Maven development.

1. Run ./scripts/setup.ps1 in PowerShell 7 (or bash scripts/setup.sh on Linux). This creates private local configuration files.
2. Run docker compose up -d --build --wait.
3. Open http://localhost:8080 and sign in as a fictional demo user using the locally configured password.

To enable the edge, Grafana and Prometheus, run:

~~~sh
docker compose -f compose.yaml -f compose.monitoring.yaml up -d --no-build --wait
~~~

Open the edge at http://localhost:8081, Grafana at http://localhost:3000 and Prometheus at http://localhost:9090. These services are local only.

## How the jobs work

The API accepts a generation request with an idempotency key and returns HTTP 202 and a job ID. QUEUED and RUNNING jobs hold a credit. A successful job spends one credit; a failed job releases it. The worker can retry a job up to three attempts and recover queued jobs or expired leases. The database is the source of truth, so duplicate messages cannot claim an already-running job.

## Deployment

Use a new image tag with ./scripts/deploy.ps1 -Tag release-1 (or bash scripts/deploy.sh release-1). To roll back, use ./scripts/rollback.ps1 -Tag with an existing known-good tag (or the Bash script). Never delete the database or queue volumes for a rollback. See the actual [rollback rehearsal](evidence/infrastructure/02-release-rollback-rehearsal.txt).

## Assignment results

| Task | Files / evidence |
|---|---|
| 1. Queue and credits | [Job tests](evidence/queue/) and [ownership check](evidence/security/07-access-denied.png) |
| 2. Deployment | Compose, Dockerfile, scripts and [rollback test](evidence/infrastructure/) |
| 3. Monitoring | [Monitoring report](docs/monitoring-report.md) |
| 4. Load testing | [50-user report](docs/load-test-report.md) and [comparison chart](docs/load-test-comparison.svg) |
| 5. Incident | [Postmortem (PDF)](docs/postmortem.pdf) |
| 6. Application security | [Security report](docs/security-report.md) |
| 7. DevSecOps | CI workflow, [security checks](docs/security-report.md), [incident runbook](docs/incident-runbook.md) |

## Diagrams

[System architecture](docs/architecture.svg) | [Trust boundaries](docs/security-boundaries.svg) | [Security risk map](docs/security-assessment.svg)

## Notes

This is a single-laptop demo, not a production security or performance guarantee. Actual results and limitations are included in the reports. Keep .env and .env.db private. See [AI assistance disclosure](AI-ASSISTANCE.md).
