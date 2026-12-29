# Security retest results — actual local fictional application

Date: 30 December 2026 IST. No external targets were contacted. Read-only checks and bounded 40-request ping bursts were run on loopback. Test data is fictional.

| Check | Observed | Result |
|---|---|---|
| Alice accesses own recovered job | HTTP 200 | Pass |
| Bob accesses same Alice job | HTTP 404 | Pass |
| Direct local metrics endpoint | HTTP 200 | Before: reachable only on loopback debug port |
| Same metrics route through Nginx edge | HTTP 404 | After: private diagnostic route blocked |
| /.env through edge | HTTP 404 | Pass |
| 40 direct ping requests | 40 HTTP 200 | Before edge control |
| 40 edge ping requests | 34 HTTP 200, 6 HTTP 429 | After: rate limit active |
| studio_app / studio_worker role flags | not superuser, cannot create DB/roles | Pass |
| PostgreSQL RLS | enabled on both studio_users and video_jobs | Pass |
| Worker owner-data SELECT | denied by column privilege | Pass |
| Worker state UPDATE | allowed | Pass |
| Application DELETE jobs | not allowed | Pass |
| Bob RLS transaction reads Alice's same job | 0 rows | Pass |
| Alice RLS transaction reads own job | 1 row | Pass |

Raw evidence: [08-local-security-retest.json](../evidence/security/08-local-security-retest.json), [09-database-permissions.txt](../evidence/security/09-database-permissions.txt). Previous user capture [07-access-denied.png](../evidence/security/07-access-denied.png).

**Measurement context:** 40 read-only requests with PowerShell parallel throttle 12 from the same local client, each phase sequential. Server CPU and network activity were not controlled for this security demonstration; this is a functional rate-limit retest, not a benchmark. Six rejected requests prove the control is active under this burst, not that all automated extraction is prevented. Direct debug port is loopback only and must not be exposed. Nginx does not implement advanced managed WAF signatures, distributed identity-aware rate limits or an interactive bot challenge. Production should add those controls, HTTPS, monitoring and trusted proxy handling.


## Local educational bot challenge — additional verified control
The Nginx edge now applies rate limiting to both page and API paths, blocks private routes, and requests a signed, expiring proof-of-work challenge for selected suspicious crawler user agents. The separate local Python challenge service checks a short-lived signed nonce, bounded SHA-256 proof, replay cache and signed pass cookie; the normal application authentication and ownership checks remain separate. User-agent-based selection is spoofable, puzzles can be solved by bots, replay state is in-memory/test-only, and a pass does not establish human identity. A production managed WAF with TLS, bot scoring, per-account rate limits, distributed replay storage and adaptive challenges would be needed. This is deliberately a local demonstration, not a claim to defeat sophisticated scrapers.

Actual retest: normal ping 200; selected crawler without proof 403; challenge endpoint 200; valid proof 200; crawler ping with pass 200; nonce replay 409; protected API without application login still 401. All 7 expected outcomes passed. Follow-up ordinary edge regression: direct 40x200, edge 31x200 + 9x429, owner/cross-owner and blocked diagnostic/env paths still pass. These are bounded local checks; no abusive traffic or external targets. Raw [challenge evidence](../evidence/security/10-bot-challenge-retest.json) and [edge regression](../evidence/security/11-edge-regression.json).
- Served bundle audit on the patched release: HTML and jobs.js HTTP 200, zero literal local credential matches, no absolute loopback API base. Public endpoint strings are configuration rather than credentials. Raw 12-served-bundle-audit.json.
- Patched container image: 11 fixable HIGH entries before runtime change, 0 HIGH/CRITICAL after rescan in the same scope. See container-scan-report.md and raw Trivy JSON.
