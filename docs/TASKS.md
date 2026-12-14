# Tasks

Status: draft backlog. Ids are stable. State: `todo`, `doing`, `done`.

## Foundations
| Id | Task | State |
|---|---|---|
| FND-1 | Flyway V1 platform schema | done (PR #1) |
| FND-2 | Docs structure and ADRs | doing (this PR) |
| FND-3 | Maven multi-module skeleton with package root `com.enzo.pms` | todo |
| FND-4 | ArchUnit rules: domain pure, application independent of adapters, adapters independent of each other | todo |
| FND-5 | Maven Enforcer rule banning Spring in `pms-domain` | todo |
| FND-6 | CI pipeline: build, test, Flyway against PostgreSQL service, OpenAPI lint | todo |
| FND-7 | Local environment with docker compose (PostgreSQL, RabbitMQ) | done |
| FND-8 | Pick authentication provider | todo |
| FND-9 | Bootstrap module and Dockerfile per container (api, outbox, cfdi, channels, notifications, night audit) | todo |
| FND-10 | docker-compose with healthchecks, CPU and memory limits, internal networks, only the API exposed | todo |
| FND-11 | Per-component PostgreSQL roles with connection limits and statement timeout | doing (roles created in compose init; table grants come with migrations) |
| FND-12 | RabbitMQ definitions file: vhost `pms`, one user per component limited to its own queues, exchange, prefetch, retry and dead-letter queues | todo |
| FND-13 | Resilience4j timeouts, retries and circuit breakers in external adapters | todo |
| FND-14 | Bulkhead test: stop the PAC mock and verify the API stays healthy | todo |
| FND-15 | Production platform: Kubernetes, cloud-agnostic, Kustomize in `deploy/`, images on GitHub Container Registry (all decided); write the manifests | todo |
| FND-16 | Revisit PgBouncer when running several replicas | todo |

## Database
| Id | Task | State |
|---|---|---|
| DB-1 | V2 inventory and guest | done (PR "Flyway V2") |
| DB-2 | V3 revenue and rates | todo |
| DB-3 | V4 front office | todo |
| DB-4 | V5 finance (append-only postings, balanced journals) | todo |
| DB-5 | V6 compliance (fiscal, SAT catalogues, CFDI, taxes, privacy, registration) | todo |
| DB-6 | V7 messaging (outbox, inbox, dead letter) | todo |
| DB-7 | V8 housekeeping, V9 sales | todo |
| DB-8 | Load SAT catalogues as seed data (verify against current SAT publications) | todo |
| DB-9 | Create application database role and RLS test in CI | todo |

## Core and ports
| Id | Task | State |
|---|---|---|
| CORE-1 | Shared kernel: Money, ids, DomainEvent, ClockProvider, TransactionRunner | todo |
| CORE-2 | Reservation aggregate and create/cancel use cases | todo |
| CORE-3 | Availability port with atomic hold and release | todo |
| CORE-4 | Outbox publisher, relay, inbox, RabbitMQ adapter | todo |
| CORE-5 | Abstract contract tests for repository and message ports | todo |
| CORE-6 | In-memory adapters for every port | todo |

## Compliance
| Id | Task | State |
|---|---|---|
| MX-T1 | `CfdiStampingPort`, provider registry, mock provider | todo |
| MX-T2 | First PAC adapter (**TBD** which PAC) | todo |
| MX-T3 | `LodgingTaxPolicy` with ISH rules per state as data | todo |
| MX-T4 | CFDI cancellation and status polling | todo |
| MX-T5 | Privacy notice, consent and ARCO workflow | todo |

## Open questions
1. Owners and estimates are not assigned yet.
2. Priority between channel manager and housekeeping for the pilot.
