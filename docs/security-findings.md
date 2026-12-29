# Security findings register (fictional local app only)

| ID | Severity | Asset / risk | Control | Evidence / retest | Owner |
|---|---|---|---|---|---|
| S-01 | High | Cross-owner job access | API owner predicate and PostgreSQL RLS | Retested: Alice 200, Bob 404; JSON evidence | Backend |
| S-02 | High | Secrets in Git/build context | .gitignore/.dockerignore, env placeholders, secret scan | Local ignored-file check and candidate literal-secret check; CI gate pending | DevOps |
| S-03 | Medium | High-rate requests or automated extraction | Local Nginx rate limit, restricted routes and signed proof-of-work for selected crawler UA | Retested 40/40 direct; edge 34/6 before challenge, 31/9 after; 7/7 challenge checks passed | Security |
| S-04 | High | Credit replay/double debit | Unique owner/request key, transaction, state machine | Existing queue screenshots and stored job state; concurrency retest pending | Backend |
| S-05 | Medium | Sensitive diagnostics exposure | Only health/prometheus enabled internally; edge denies actuator paths | Retested direct 200, edge 404 | DevOps |
| S-06 | Medium | Untrusted browser can inspect client JS | No secret/proprietary generation logic in browser; keep server side | Static bundle review; public URLs are configuration, not secrets | Product security |
| S-07 | Medium | Worker DB privilege | Column-scoped worker grant; no owner/credit access | Retested: worker owner SELECT false, state UPDATE true; RLS owner isolation verified | Database |
| S-08 | Medium | No production-managed WAF/TLS/bot scoring | Loopback proof-of-work demo only; production TLS, managed WAF, bot scoring and identity quotas required | Known limitation, no claim of deployed Cloudflare | SRE |

## Attack surface
- Browser: public HTML/CSS/JS, login/session; /api/ping, /api/csrf, /api/credits, /api/generate, /api/jobs/{id}.
- API: fictional Alice/Bob, authenticated user role; no admin UI, no uploads or public object storage. No real AI provider/integrations.
- Edge: loopback nginx proxy; direct API is local developer-only and must not be exposed externally. Managed WAF, TLS and distributed bot controls are production recommendations, not implemented cloud infrastructure.
- Private: PostgreSQL and limited application/worker roles; RabbitMQ authenticated; metrics/monitoring local. No Supabase, therefore its RLS settings are N/A; PostgreSQL RLS is implemented instead.
- Review browser bundles/network only on this owned test system. An authenticated user's own data and visible JS cannot be hidden from that user. Never attempt to evade third-party protections.
