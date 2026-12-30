# Security report

## Attack surface and risks

The browser exposes public HTML/JS, login/session and the job API. The application uses fictional Alice/Bob accounts; there is no real upload/object storage or Supabase integration. PostgreSQL RLS is used instead. RabbitMQ and monitoring are internal services; the API and DB debug ports bind to loopback. The frontend network and served JS were checked for exposed credentials and incorrect absolute local API URLs.

| Risk | Priority | Control |
|---|---|---|
| Read another user's job | High | Owner checks and PostgreSQL RLS |
| Secret leakage | High | Ignored env files, placeholders, secret scan |
| Lost or replayed credits | High | Atomic reservation, unique idempotency key, job state |
| Automated extraction | Medium | Nginx rate limits, signed proof challenge |
| Private diagnostics exposure | Medium | Block actuator and env paths at edge |
| Excess database permissions | Medium | Separate limited API and worker roles |

See the [trust boundaries](security-boundaries.svg) and [risk map](security-assessment.svg).

## Local tests and fixes

All checks used a fictional local application. The security burst was a bounded 40-request read-only test using parallel throttle 12, not a production benchmark or an attack on a third-party host.

| Test | Actual result |
|---|---|
| Access owner job vs other owner | Alice 200, Bob 404 |
| Diagnostic endpoint | Before direct 200; after through edge 404 |
| Rate limit | Before 40x200 direct; after 34x200 + 6x429 through edge |
| Follow-up edge regression | 31x200 + 9x429; private routes remained blocked |
| Database privileges | Both tables have RLS; Bob sees 0, Alice 1; worker cannot read owner column but can update state; app cannot DELETE jobs |
| Bot challenge | 7/7 expected outcomes (403 without proof, 200 after valid proof, replay 409, protected API still 401 without login) |
| Served HTML and jobs.js | Both 200, zero literal local credential matches and no absolute localhost API base |

[Access-denied screenshot](../evidence/security/07-access-denied.png) | [Before/after results](../evidence/security/08-local-security-retest.json) | [DB role audit](../evidence/security/09-database-permissions.txt) | [Bot challenge screenshot](../evidence/security/10-bot-challenge-page.png) | [Challenge retest](../evidence/security/10-bot-challenge-retest.json) | [Edge regression](../evidence/security/11-edge-regression.json) | [Bundle audit](../evidence/security/12-served-bundle-audit.json)

The challenge is educational and signs a short-lived nonce with a replay check and pass cookie. User-agent selection is spoofable; a solved proof does not establish human identity. No real managed WAF or production TLS is deployed. Production should use managed WAF/bot scoring, TLS, per-account rate limits, distributed replay state and monitored access.

## DevSecOps

The [GitHub Actions workflow](../.github/workflows/security.yml) runs Java/DB tests, image build, Gitleaks, Trivy dependency/configuration and image scans. Failed tests/builds, leaked secrets and fixable high/critical findings block the release. Other severities/unfixed findings need risk review. The two security alerts are repeated authorization failures and abnormal API traffic in Prometheus. For response steps, see the [runbook](incident-runbook.md).

Actual local checks:

| Check | Result / evidence |
|---|---|
| Java/DB tests | [2 passed](../evidence/ci/01-local-maven-tests.txt) |
| Final Gitleaks | [7 commits scanned, 0 leaks](../evidence/ci/09-final-gitleaks.txt) |
| Trivy dependency/configuration | [0 HIGH/CRITICAL in reported POM and Dockerfile scope](../evidence/ci/10-final-trivy-fs.json) |
| Original release-2 image | [11 HIGH, 0 CRITICAL](../evidence/ci/06-trivy-image-retry.json) |
| Patched release-3 image | [0 HIGH/CRITICAL in reported image and Java JAR scope](../evidence/ci/07-trivy-release3.json) |
| Patched image functional check | [202, same ID on repeated key, successful job and one credit spent](../evidence/ci/08-release3-functional-smoke.json) |

The runtime stage changed from the Ubuntu-based Temurin JRE to the Java 21 Alpine image with apk upgrade. The application code was unchanged. Both image scans were actually run with Trivy 0.64.1. The old release-2 image is retained locally for rollback/evidence; don't deploy it as the preferred release. See [final scan summary](../evidence/ci/11-final-scan-summary.txt).

The POM scan warned about dependency versions not resolved, and other third-party service images were not scanned. These results do not prove zero vulnerabilities. GitHub CI had not run at the time these local reports were written; verify its actual result after publishing.
