# DevSecOps release gates
CI checks defined in .github/workflows/security.yml: Java tests, container build, Gitleaks Git-history scanning, Trivy source dependency/configuration scan, Trivy built-image scan. A nonzero exit blocks the workflow for failed tests/build/secrets or fixable HIGH/CRITICAL vulnerabilities/configuration findings. Lower severity and unfixed findings are reviewed as warnings; critical unfixed findings require explicit risk review before production. A workflow failure must not be bypassed merely to publish. Pin verified image digests in a hardened release pipeline, restrict workflow permissions, and require branch protection/review in production. This repository deploys locally; no production credentials or deployment are configured.

Security alerts are configured in monitoring/alerts.yml: repeated authorization failures and abnormal API volume, plus frontend failure, worker failure, queue backlog and API errors. Prometheus local alert states are visible at http://localhost:9090/alerts. Alert delivery to a real on-call channel is not configured in this fictional demo. A production system needs authenticated alert routing, incident ownership and notification tests.

Scans are real only when their actual logs/CI result are captured. A configured scanner is not proof of no vulnerabilities.

Actual local verification is in [container-scan-report.md](container-scan-report.md). CI has not been pushed or executed remotely per owner instruction.
