``# Video Studio — fictional DevSecOps demo

A local Spring Boot (Java 21) application, PostgreSQL, RabbitMQ and separate worker. It simulates video generation for 30 seconds; it does not call paid AI services or use real customer data.

## Run locally
Prerequisites: Docker Desktop/Compose and Git; Java 21 for Maven development.
- Windows PowerShell: `./scripts/setup.ps1`; Bash: `bash scripts/setup.sh`. These create random local secrets only if the files do not exist. On Windows, use PowerShell 7. Keep `.env` and `.env.db` private; never commit either.
- `docker compose up -d --build --wait`
- Open http://localhost:8080 and sign in as fictional Alice or Bob using the corresponding locally generated password.
- `docker compose ps`; `docker compose logs --tail 50 api worker`.

## Queue and credits
POST /api/generate accepts a UUID Idempotency-Key and returns HTTP 202 and a job ID. GET /api/jobs/{id} is scoped to the authenticated owner. The database locks the owner's row before reservation, and a unique (owner, request key) constraint deduplicates retries. QUEUED/RUNNING holds a credit; SUCCEEDED spends it; FAILED releases it. The worker claims queued work atomically, retries at most three attempts, and reconciles expired RUNNING leases and old queued jobs. RabbitMQ is private; the DB remains the source of truth. Duplicate delivery is harmless because a claim only succeeds from QUEUED. First attempts can be deliberately failed in this fictional demo through DEMO_MODE=once or always.
Evidence is in evidence/queue/ and evidence/security/. Screenshots are real captured local tests; the worker-stop screenshot is paired with the exact recovered job's database query.

## Deployment and rollback
Use a unique tag per release: `./scripts/deploy.ps1 -Tag release-1` (or `bash scripts/deploy.sh release-1`). Verify the local UI, API and health before promotion. Roll back to a **known existing** image: `./scripts/rollback.ps1 -Tag release-1` (or the Bash counterpart). Rollback changes image only, preserves named DB/queue volumes, and assumes schema compatibility. Do not use `down -v` on an existing installation. Schema init scripts only run on a fresh database; later schema changes require reviewed migrations and backups.
Database and API debug ports bind to loopback; queue is internal. This is a single-host demo, not production high availability. Use HTTPS, proper identity management, secret vault and network isolation in production.

## AI assistance
[Disclosure and independent verification checklist](AI-ASSISTANCE.md).

## Assignment deliverables
- [Architecture](docs/architecture.mmd) · [Security boundaries](docs/security-boundaries.mmd) · [Risk map](docs/security-assessment.mmd)
- [Monitoring setup](docs/monitoring.md) · [Live monitoring evidence](docs/monitoring-evidence.md)
- [Security findings](docs/security-findings.md) · [Measured retest](docs/security-retest.md)
- [Incident postmortem (3-page PDF)](docs/postmortem.pdf) · [Editable source](docs/postmortem.md) · [Incident runbook](docs/incident-runbook.md)
- [CI release gates](docs/release-gates.md) · [Isolated load-test instructions](load/README.md) · [Measured load report](docs/load-test-report.md) · [Comparison chart](docs/load-test-comparison.svg)


- [Submission readiness checklist](docs/submission-checklist.md)

- [Evidence index](docs/evidence-index.md)

- [Final requirements cross-check](docs/final-requirements-check.md) · [Actual container scan and remediation](docs/container-scan-report.md)
