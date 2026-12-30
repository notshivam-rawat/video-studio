# Monitoring report

## Setup

Build the API image and start the monitoring overlay as shown in the README. Grafana: http://localhost:3000/d/video-studio/video-studio-operations. Prometheus: http://localhost:9090/targets and /alerts.

The dashboard tracks request rate, API errors and average latency, queued/running jobs, job failure rate, worker health and the frontend contract. All three Prometheus targets were UP in the [actual metrics snapshot](../evidence/monitoring/01-live-metrics.json).

![Grafana dashboard during the real local test](../evidence/monitoring/03-grafana-dashboard.png)

The first dashboard capture contained two no-data panels. The failed-job expression was corrected and the real query then returned 1/6; zero fallbacks were added for absent 5xx/rejection series. Average latency is not p95; see the load test for p95.

## Alerts

| Alert | Condition | Action |
|---|---|---|
| FrontendJourneyBroken | Contract/ping fails for 1 minute | Check URL and edge, rollback if needed |
| WorkerUnavailable | Worker down or polling stalled | Check worker, queue and DB |
| QueueBacklog | More than 20 queued for 1 minute | Check consumer health and capacity |
| ApiServerErrors | Elevated 5xx rate | Trace requests and dependency failures |
| RepeatedAuthorizationFailures | Over 10 rejected API requests in 2 minutes, for 30s | Review access logs |
| AbnormalApiVolume | API rate above 10/s for 30s | Check rate limits |

Rules live in [alerts.yml](../monitoring/alerts.yml). No real on-call delivery channel is configured.

## Incident drill

An isolated fixture served frontend JavaScript using the wrong localhost API URL, even though ping was healthy. The real FrontendJourneyBroken alert fired in **86 seconds**, below five minutes. The fixture was stopped and the normal probe restored. All three targets returned UP, frontend contract 1 and no firing alerts.

![Real alert firing](../evidence/monitoring/06-exact-frontend-incident.png)

[Alert measurement](../evidence/monitoring/06-exact-frontend-incident.json) | [Recovery](../evidence/monitoring/07-final-recovery.json) | [Drill script](../scripts/incident-drill.ps1)

The [structured request/job trace](../evidence/monitoring/05-request-job-trace.jsonl) follows one genuine fictional job ID from API acceptance to worker completion. The probe checks the served frontend contract and health, not a full authenticated video generation canary. Production needs a non-billable end-to-end browser test and on-call routing.
