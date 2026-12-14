# ADR 0007: One container per component, bulkhead isolation

Status: accepted

## Context
A PMS has parts with very different load and failure behaviour: interactive API calls at the front desk, CFDI stamping
against an external PAC, channel manager sync with rate limits, notifications, and a heavy nightly audit. If they share one
process, a slow PAC, a channel retry storm or a night audit can exhaust threads, memory or database connections and take
the front desk down. We want a failure or overload in one component to stay inside that component (bulkhead pattern).

[ADR 0001](0001-hexagonal-modular-monolith.md) keeps one codebase and one domain model. This ADR separates how it is
deployed.

## Decision
- **One codebase, several deployables.** Each runtime component is its own container image, built from its own
  bootstrap module that includes only the adapters it needs:

  | Container | Role | Talks to |
  |---|---|---|
  | `pms-api` | REST API (and GraphQL later) for UI and partners | PostgreSQL, RabbitMQ (publish via outbox only) |
  | `pms-worker-outbox` | outbox relay: reads unsent events, publishes to the broker | PostgreSQL, RabbitMQ |
  | `pms-worker-cfdi` | CFDI stamping, cancellation, status polling | PostgreSQL, RabbitMQ, PAC (external) |
  | `pms-worker-channels` | channel manager push and pull, reconciliation | PostgreSQL, RabbitMQ, OTAs (external) |
  | `pms-worker-notifications` | email, WhatsApp, SMS | PostgreSQL, RabbitMQ, providers (external) |
  | `pms-worker-night-audit` | night audit and scheduled jobs | PostgreSQL |
  | `postgres` | database | |
  | `rabbitmq` | broker | |

  More workers (reporting, integrations, webhooks) follow the same pattern.
- **Hexagonal fit.** A worker is just another driving adapter (a message consumer or scheduler) calling the same inbound
  ports. No domain code is duplicated.
- **Module layout.** `pms-bootstrap` is replaced by one thin module per container: `pms-app-api`,
  `pms-worker-outbox`, `pms-worker-cfdi`, `pms-worker-channels`, `pms-worker-notifications`, `pms-worker-night-audit`.
  Each depends only on the adapters it uses, so for example the API image has no PAC client on its classpath.
- **One Dockerfile per component** under `docker/<component>/Dockerfile` (multi-stage build, non-root user, JRE-only
  runtime image, health endpoint). One `docker-compose.yml` for local development and CI.
- **Bulkhead mechanisms** (all required):
  1. *Resource limits per container*: CPU and memory limits and restart policy, so a runaway worker cannot starve the API.
  2. *Separate database roles and pools per component*: each container uses its own PostgreSQL role (non-owner, so RLS
     applies) with its own `connection limit`, its own small pool, and `statement_timeout`. The API pool is never shared
     with workers.
  3. *Separate queues per consumer group*: own queues, prefetch limit, retry and dead-letter queue per worker. A broken
     PAC makes the CFDI queue grow; it does not block other queues. Separate RabbitMQ users or vhosts per component where practical.
  4. *Timeouts, retries with backoff and circuit breakers* around every external call (PAC, channels, payment gateway,
     notification providers), in the adapter, not in the domain.
  5. *Network separation*: only `pms-api` is exposed. Workers, PostgreSQL and RabbitMQ sit on internal networks; workers
     reach the internet only through their own egress path.
  6. *Independent scaling and deploys*: each container scales and restarts on its own. The API does not depend on a worker
     being up.
  7. *Health checks and readiness* per container; the API stays ready when a worker is down.
- **Asynchronous by default across containers.** The API never calls a worker synchronously. It writes state plus an
  outbox event; workers react. Stamping and channel sync are therefore eventually consistent and the UI shows their status.
- **Shared fate that remains.** PostgreSQL and RabbitMQ are still shared. Mitigate with per-role connection limits,
  timeouts, a read replica for reporting later, and a second broker vhost. A database outage still stops everything; plan
  backups and high availability separately.

## Alternatives considered
- Single image started with a profile per role: simpler build, but every image carries every adapter and dependency, so the
  separation is weaker.
- Microservices with their own databases: strongest isolation, but distributed transactions for availability and billing
  and a much larger operations cost for the team.
- One process with thread pools as bulkheads: no protection from memory, CPU or crash propagation.

## Consequences
- More images, pipelines and configuration to maintain; compose files and Dockerfiles become part of the codebase.
- Local development needs Docker. A single-process dev mode (all adapters, in-memory broker) stays available for fast tests.
- Observability must correlate across containers (correlation id from HTTP header into events, shared trace context).
- Production orchestration (Kubernetes, ECS or other) is **TBD**; compose is local and CI only.
- Architecture tests also check that a bootstrap module does not include adapters it should not.

## Open questions
1. Production platform (Kubernetes, ECS, other) and image registry.
2. Do we add PgBouncer between containers and PostgreSQL from the start?
3. Separate RabbitMQ vhost per component, or per environment only?
