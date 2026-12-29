# 50 concurrent synthetic users
Never run on a third-party host, real customer database or the normal Video Studio project. Use an isolated Compose project with a fresh named data volume and different loopback ports. The overlay seeds 50 fictional load1...load50 accounts. A random STUDIO_LOAD_PASSWORD is local/ignored; do not pass it on a command line or print it.

Test: k6 per-vu-iterations, 50 VUs each retrieve CSRF then POST one generate request with a distinct idempotency key. Capture actual summary, status counts, database queue-state snapshot at fixed elapsed time, and test environment. Record p95 and acceptance rate; compare worker concurrency 1 vs 3 with separate fresh test projects, identical job duration and 50 users. Parallel workers change drain rate, not necessarily API latency. Avoid claiming before/after until runs are complete. Keep the original demo data untouched.

Use the same image and host; stop each isolated test stack after capture rather than deleting volumes without review.
