# Local security scan and remediation report

## Actual results (30 Dec 2026 IST)
| Check | Observed result | Evidence |
|---|---|---|
| Java context and DB integration | 2 tests, zero failures/errors | [01-local-maven-tests.txt](../evidence/ci/01-local-maven-tests.txt) |
| Gitleaks committed history (b5b1192) | 6 commits, no leaks found, exit 0 | [02-gitleaks.txt](../evidence/ci/02-gitleaks.txt) |
| Trivy filesystem POM + Dockerfile (b5b1192) | No HIGH/CRITICAL findings reported in POM; Dockerfile 20 checks passed, 0 failures | [03-trivy-fs.json](../evidence/ci/03-trivy-fs.json) |
| Trivy initial image scan | Timed out while analyzing a layer after cold DB download; no valid result | [04-trivy-image.txt](../evidence/ci/04-trivy-image.txt) |
| Trivy retry, original release-2 | 11 HIGH, 0 CRITICAL entries; all 11 had fixed versions | [06-trivy-image-retry.json](../evidence/ci/06-trivy-image-retry.json) |
| Trivy rescan, patched release-3 | 0 HIGH, 0 CRITICAL entries reported in scanned Alpine OS and Java artifact; exit 0 | [07-trivy-release3.json](../evidence/ci/07-trivy-release3.json) |
| Release-3 functional retest | HTTP 202, same job on repeated key, SUCCEEDED once, one fictional credit captured; no held credit left | [08-release3-functional-smoke.json](../evidence/ci/08-release3-functional-smoke.json) |

## Actual remediation
The previous runtime image used Temurin Java 21 JRE on Ubuntu 26.04. Findings were base-layer glibc/locales, login/passwd and Go stdlib in the base-supplied pebble binary, not HIGH/CRITICAL findings in the application's Java JAR. Changed only the runtime stage to the official Java 21 Alpine variant and applied apk upgrade at build (the Java build and application code remained unchanged). The original tested image is retained as release-2 for evidence/rollback history, not recommended for new deployment. Rescanned release-3 with the same Trivy scanner version 0.64.1 and freshly cached databases; result was 11 to 0 HIGH/CRITICAL entries. Both scans were actual image archives, not predicted results.

- Before digest: sha256:e9a51b210f46055cf45afcf556a13d7a8cf6b785471db988a3ae5def095b19ec
- After digest: sha256:2dabe5a51ffbbdb60573d07e8d8e522febbebe34da086dd872094b659ede9ce2

Release-3 reported Alpine 3.24.4. This does not prove that no vulnerabilities exist: severity filter, scanner version/database date, analyzer coverage and unscanned other third-party service images are limitations. Rebuild and rescan on dependency/base updates. The load benchmark used release-2's identical application code on its earlier runtime, and is not a measured release-3 performance claim; release-3's real functional smoke check is separate.

CI workflow remains local and has not been run on GitHub because the owner instructed no further push. Local redacted secret, dependency/configuration, image scan and tests were actually run. CI is configured to block secret findings, failed tests/builds and fixable HIGH/CRITICAL findings, with informational warnings and risk-review requirements. Do not claim a remote CI green run.

Final clean-clone check of source checkpoint ed20b6f: Gitleaks no leaks in 7 commits; Trivy FS 0 HIGH/CRITICAL in reported pom.xml and Dockerfile scope. Trivy reports unresolved dependency versions may prevent child enumeration; the built image/JAR was independently scanned. See evidence/ci/09-final-gitleaks.txt, 10-final-trivy-fs.json and 11-final-scan-summary.txt.
