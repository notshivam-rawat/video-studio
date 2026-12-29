# Incident postmortem — fictional EDXSO incident

**Status:** repaired in the supplied scenario; credit reconciliation remains outstanding at 14:10 IST.
**Scope:** This is analysis of the assignment's fictional timeline, not an incident observed in a real customer system. All suggested owners are roles, not named EDXSO employees.

## 1. Summary and impact
At 10:05 IST on Friday, a new production frontend was manually deployed. By 10:20 every Generate Video action failed while sign-ups continued. The frontend had an environment configuration defect: it attempted to call http://localhost:8000/api instead of the production API. In a customer's browser, localhost means the customer's device. The frontend could load and the server could look healthy while the end-to-end journey was broken. The old version was restored at 14:10. The supplied incident reports 312 failed generations; credits had not yet been refunded. The count is attempts, not necessarily 312 distinct customers or 312 distinct transactions. We cannot estimate financial impact without the credit ledger and unit cost. At the time of restoration, customer credits remained the priority.

## 2. Timeline (IST, from the assignment)
| Time | Event |
|---|---|
| 10:05 | New frontend released manually |
| 10:20 | Generate Video fails for users; credits still deducted |
| 12:40 | First complaint received via WhatsApp |
| 13:30 | Developer identifies localhost API address |
| 14:10 | Previous version restored; 312 failed generations, credits unresolved |

Time from known failure to first complaint: 2 h 20 min. Time from known failure to restoration: 3 h 50 min. Root cause identified 3 h 10 min after known failure. Exact onset between release and 10:20 is not established.

## 3. Root cause and contributors
The frontend used a development API base URL in a production artifact. Manual deployment allowed an unverified build to reach production. A successful page load or server heartbeat does not test authentication, routing, frontend configuration, job acceptance, queue or credit accounting. There was no automated production-like journey gate or immediate on-call alert for this defect. Credits were deducted before successful completion, making a failed journey financially visible to users. The response relied on a complaint, then manual diagnosis and rollback.

This is a system/process failure, not a person's fault. We should make the correct action easy: environment-specific configuration checks, repeatable releases, explicit approval, quick rollback, synthetic probes and a transactional credit state machine.

## 4. Detection and containment
Triage: check frontend deploy version and configuration, browser console/network error, API request count and error rate, worker health, queue length, and credit anomalies. A frontend synthetic probe must fetch the actual served HTML/JS through the same edge and reject absolute loopback API URLs. An API heartbeat alone would miss this incident. The demo's frontend contract probe checks the served content and API health every 15 seconds, and alerts after one minute of failure. This is an approximation, not a full browser Generate Video synthetic. In production add a Playwright canary with a separate non-billable test account or sandbox; never consume customer credits.

Contain: freeze deployments; rollback to the last known good artifact; if credits still deduct on failures, disable generation or the affected billing operation until verified. Preserve deployment hashes, configuration, request IDs, job IDs, ledger records and relevant logs. Avoid copying customer data into public documents. Verify rollback with an end-to-end canary, not just container status. Communicate the incident, impact range, restoration and refund ETA to stakeholders.

## 5. Reconcile credits
1. Establish affected time window and deploy version, including timezone conversion. Freeze a copy of the relevant ledger and generation/job audit records.
2. Join failed or abandoned generation attempts to ledger reservations/deductions using job ID or idempotency key, not customer name alone. Include requests that failed before a job ID was created by inspecting transactional request IDs.
3. Group by original unique credit transaction, exclude successfully completed jobs, and exclude prior refunds. Identify affected user count, aggregate refundable amount and reconciliation gaps. Do not assume one attempt equals one credit.
4. Review a dry-run manifest: original debit ID, account ID, amount, reason, outcome, refund idempotency key. Restrict access; require finance/incident-lead signoff before posting real refunds.
5. Atomically create an append-only compensating ledger entry keyed by original debit ID (unique constraint) or release its held reservation. Re-running the reconciliation must have no additional effect. Never delete the original debit.
6. Compare totals before/after, review exceptions and send individual customer notifications only through approved channels. Record unresolved items and audit trail.

The demo represents credits using job states; QUEUED/RUNNING reserve, SUCCEEDED spends, FAILED releases. This avoids deducting before success, but production would need an immutable ledger and reconciliation transaction with unique refund keys, plus properly authorized refunds.

## 6. Corrective actions
| Priority | Owner (role) | Action | Definition of done |
|---|---|---|---|
| P0 | Release engineer | Block absolute dev/localhost API URL in production frontend artifact | Build test and deployed smoke check reject bad URL |
| P0 | Product/backend | Reserve credits; capture on success only; idempotent retries/refunds | Integration tests prove no double debit, failure releases |
| P0 | SRE | Add frontend journey alert and on-call notification route | Non-billable canary alerts in under 5 minutes |
| P0 | Finance/incident lead | Reconcile affected credit transactions | Dry-run approved; unique refunds posted and reconciled |
| P1 | DevOps | Build tagged image, automated deployment/checks, one-command rollback | Rehearsed rollout/rollback with persistent data preserved |
| P1 | QA | Contract tests for production frontend/base URL and API | CI rejects wrong base URL, missing credentials, broken routes |
| P1 | SRE | Record structured request/job IDs, error rate and credit anomalies | Dashboard links error to trace and job; no secrets in logs |
| P2 | Security | Require reviewed changes and scan artifacts/dependencies | Release blocks critical/high actionable findings and secrets |

Review action completion with evidence, not labels. The supplied fictional timeline is immutable; any demo alerts/tests are separate measured results.
