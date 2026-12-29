# Incident response runbook
1. **Triage:** record alert time, version, affected journey, severity, owner. Check Prometheus/Grafana, Compose ps, structured API and worker logs. Correlate request ID with job ID. Do not export tokens, passwords or customer data.
2. **Contain:** pause release; disable affected operation at a trusted edge if unsafe; isolate abusive sources using rate limits. For worker failure, retain queue/DB volumes; avoid deleting volumes or replaying unverified jobs.
3. **Preserve evidence:** timestamps, version/hash, sanitized logs, relevant test job IDs, alert state, configuration changes. Restrict real evidence.
4. **Remediate:** rollback a known good image, correct configuration, rotate exposed credentials through approved processes, reconcile held/failed credits with idempotency.
5. **Recover:** verify API and actual frontend journey, credit invariants, job retry, queue backlog and alert recovery. Compare to normal baseline.
6. **Communicate:** update incident lead and stakeholders with observed facts, impact, known limitations, next update and actions; use approved communication channels.
7. **Follow-up:** blameless postmortem, action owners, priorities, deadlines and retest evidence.
