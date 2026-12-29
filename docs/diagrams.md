# Architecture and trust boundaries
## architecture.mmd

~~~mermaid
flowchart LR
  U["Fictional browser / test client"] -->|"HTTP loopback (TLS required in production)"| E["Nginx edge: rate limit, private-route block, bot proof"]
  E --> CH["Local signed proof-of-work service"]
  E --> A["Spring Boot API: Auth, CSRF, idempotency, credits"]
  A -->|"studio_app / RLS"| D[("PostgreSQL: owner-scoped jobs")]
  D <-->|"lease & status only"| W["Separate Spring worker"]
  W <-->|"durable queue / retries"| Q[("RabbitMQ")]
  S["Frontend contract probe"] --> E
  P["Prometheus + alerts"] --> A
  P --> W
  P --> S
  G["Grafana (local read-only viewer)"] --> P
  CI["CI: tests, secret/dependency/image scans"] -->|"tagged release"| A
  CI --> W
~~~

## security-boundaries.mmd

~~~mermaid
flowchart LR
  subgraph Untrusted["Untrusted clients"]
    A["Alice / Bob (fictional)"]
    B["Automated client"]
  end
  subgraph Edge["Loopback demo trust boundary"]
    E["Nginx: rate limits, safe methods, deny private paths, bot proof"]
    API["API: authentication + CSRF + owner checks"]
    E --> CH["Challenge: signed nonce, replay check, proof cookie"]
    E --> API
  end
  subgraph Private["Private service network"]
    DB[("Postgres: RLS + role grants")]
    W["Worker: limited job update role"]
    MQ[("RabbitMQ: auth, internal only")]
    P["Metrics / monitoring"]
    W <--> MQ
    W --> DB
    P --> W
  end
  A --> E
  B --> E
  API -->|"owner scoped transaction"| DB
  P --> API
  X["Browser bundle: public UI logic only"] --> A
  C["CI secret scanning / local env secrets"] -.-> API
~~~

## security-assessment.mmd

~~~mermaid
flowchart TD
    R["Demo risk map"] --> H["HIGH: cross-owner access"]
    R --> M["MEDIUM: high-rate extraction"]
    R --> S["HIGH: credentials in artifacts"]
    R --> F["HIGH: credits lost/replayed"]
    H --> HC["Owner predicate + RLS; evidence/security/07-access-denied.png"]
    M --> MC["Nginx rate limit; 40 direct accepted; 6 edge 429 in bounded test"]
    S --> SC["Ignored env, placeholder example, CI scan; no secret values logged"]
    F --> FC["Idempotency key + state-derived balance; queue screenshots"]
~~~
