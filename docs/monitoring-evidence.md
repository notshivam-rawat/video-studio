# Live monitoring evidence

- All three Prometheus targets (API, worker, frontend) reported UP in 01-live-metrics.json. Initial worker data: 5 SUCCEEDED, 1 FAILED, no queued/running jobs. This snapshot is the existing fictional demo data, not the load-test baseline.
- Frontend synthetic incident drill changed only the smoke service to an invalid internal port. The application and database remained intact. Actual alert FrontendJourneyBroken fired 93 seconds after initiating the drill (02-alert-firing.json), within the five-minute requirement. The live Prometheus alerts page screenshot is 02-alert-firing.png.
- Restored the smoke monitor to its correct edge endpoint; 04-alert-recovery.json shows the frontend contract returned to 1.
- 03-grafana-dashboard.png shows the actual first Grafana dashboard capture. During review, the failed-job fraction panel returned no data because a label-bearing numerator was divided by an unlabeled aggregate. The corrected expression sums both sides; actual query returned 0.16666666666666666 (1 failed / 6 terminal jobs). 5xx and rejected request panels now use zero fallback when no matching series exists; consult the API/worker health panel before interpreting zero.
- No external on-call delivery or real production system was used. The screenshots are automated browser captures of actual running services on the local test environment, not recreated images.
- Exact isolated incident fixture served a wrong localhost API URL while its ping returned the successful text. The actual frontend incident alert fired in 86 seconds (06-exact-frontend-incident.json and run log), proving the probe detects configuration mismatch rather than merely a dead API.
- 05-request-job-trace.jsonl joins the actual accepted API job with its request ID and the worker logs for the identical UUID through SUCCEEDED.

- 06-exact-frontend-incident.png captures the actual firing alert; 07-final-recovery.json verifies all three targets UP, frontend contract 1, API UP, and no firing alerts after fixture restoration.
