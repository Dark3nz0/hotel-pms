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
- Production orchestration is **Kubernetes, without lock-in to a cloud** (see "Production platform" below). Compose is for
  local development and CI only.
- Architecture tests also check that a bootstrap module does not include adapters it should not.

## Production platform
Decision: **Kubernetes, kept cloud-agnostic.**
- One Deployment per component (same split as the compose services), with resource requests and limits, readiness and
  liveness probes, and NetworkPolicies matching the compose networks (only the API is exposed through an ingress).
- Manifests live in the repo (`deploy/`, **Kustomize**: a `base/` plus overlays per environment or cloud). No cloud-specific resource types in the
  base manifests; cloud differences go in overlays (ingress class, storage class, load balancer annotations).
- Configuration from environment variables and Kubernetes Secrets or an external secrets operator behind the `secret_ref`
  reference. No cloud SDK in the core.
- PostgreSQL and RabbitMQ are provided as a managed service or an operator, chosen per environment; the application only
  needs a JDBC URL and an AMQP URL.
- Images are plain OCI images. Registry is **GitHub Container Registry** (`ghcr.io`); a customer environment that requires another registry only changes the image name in its overlay.
- A managed Kubernetes (EKS, GKE, AKS) or an on-premise cluster are all valid targets; ECS is not used because it ties the
  deployment to one cloud.

## PgBouncer
Decision: **not now.** Each component keeps its own small pool and its own database role with a connection limit.
Recommendation for later: add PgBouncer (transaction pooling) when we run several replicas of a component or when the sum
of pools approaches `max_connections`, or use the managed pooler of the database provider. It is compatible with our
row-level security because the tenant is set with a transaction-scoped `set_config(..., true)`. Prepared statements and any
session-level setting must be reviewed when it is introduced. Revisit when replicas are introduced (task FND-16).

## RabbitMQ isolation
Decision: **one vhost per environment (`pms`), and one RabbitMQ user per component limited to its own queues.**
- Each component user gets configure, write and read permissions only on its own queue names (for example `pms.cfdi.*`),
  plus read access to the shared `pms.events` exchange and write access only where it publishes.
- A vhost per component is rejected: it would break the shared `pms.events` exchange unless bridged with shovel or federation.
- Kafka was considered. It has no vhosts and isolates with ACLs and quotas, and adds replay, but it is heavier to run and
  retry and dead-letter handling is manual. We stay on RabbitMQ for v1; the broker port ([ADR 0002](0002-outbox-and-broker-port.md))
  keeps a Kafka adapter possible if replay or analytics become a requirement.
- Implementation: RabbitMQ definitions file (users, permissions, exchange, queues, dead-letter queues) loaded at startup,
  versioned in the repo (task FND-12).

## Open questions
None pending. Revisit PgBouncer when replicas are introduced (FND-16).
