# Tasks

Status: draft backlog. Ids are stable. State: `todo`, `doing`, `done`.

## Foundations
| Id | Task | State |
|---|---|---|
| FND-1 | Flyway V1 platform schema | done (PR #1) |
| FND-2 | Docs structure and ADRs | doing (this PR) |
| FND-3 | Maven multi-module skeleton with package root `com.enzo.pms` | done (domain, application, adapter-persistence, app-api, architecture-tests; other adapter and worker modules are added with their capability) |
| FND-4 | ArchUnit rules: domain pure, application independent of adapters, adapters independent of each other | done |
| FND-5 | Maven Enforcer rule banning Spring in `pms-domain` | done (also `pms-application`) |
| FND-6 | CI pipeline: build, test, Flyway against PostgreSQL service, OpenAPI lint | doing (`build` workflow runs `./mvnw verify`; Flyway and OpenAPI lint pending) |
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
| FND-17 | Conformance suite skeleton, `@wip` scenarios, CI dry run ([ADR 0008](adr/0008-executable-conformance-suite.md)) | done |
| FND-18 | Test profile `testkit`: throw-away tenants with opaque tokens (`/test/tenants`), `/test/clock`, `/test/whoami`; module `pms-adapter-testkit`, built only with `-Ptestkit`. The mock PAC moves to MX-T1, where `CfdiStampingPort` is defined | done |
| FND-19 | GitHub ruleset `main-protection`: PR required, `conformance` check required, no force push or deletion | done |
| FND-20 | Align conformance paths and payloads with `pms-v1.yaml`, remove `@wip` per capability | todo |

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
| MX-T1 | `CfdiStampingPort`, provider registry, mock provider (the mock PAC the conformance suite needs, see FND-18) | todo |
| MX-T2 | First PAC adapter (**TBD** which PAC) | todo |
| MX-T3 | `LodgingTaxPolicy` with ISH rules per state as data | todo |
| MX-T4 | CFDI cancellation and status polling | todo |
| MX-T5 | Privacy notice, consent and ARCO workflow | todo |

## MVP scope (proposed, not confirmed by the product owner)
Goal: one hotel can run daily operations legally in Mexico, end to end, without a second system.

In the MVP: platform (PL-1 to PL-5), inventory and rates basics, front office (FO-1 to FO-4, FO-7), room status and daily
tasks (HK-1, HK-2), folio, payments, night audit and invoicing (FN-1 to FN-5, FN-9), and the Mexico must-haves (MX-1, MX-2,
MX-4 to MX-8). Without CFDI, taxes and guest registration a Mexican hotel cannot operate, so they are MVP, not "later".

After the MVP, in this order: channel manager (RV-3) and booking engine (RV-4), groups and sales (FO-5, SC-2, SC-3),
digital check-in and messaging (GX-1, GX-2), A/R and commissions (FN-6, FN-7), maintenance and inspections (HK-3, HK-4),
then events, loyalty, mobile keys and GraphQL.

One condition changes this: if the pilot hotel gets most of its bookings from OTAs, the channel manager (RV-3) moves into the
MVP, because entering OTA bookings by hand does not scale. Confirm with the pilot (see open questions).

## Feature tasks by area
State is `todo` unless noted. "MVP" follows the proposal above.

### Front office (FO)
| Id | Task | Req | MVP |
|---|---|---|---|
| FO-T1 | Reservation aggregate: create, modify, cancel, multi-room | FO-1 | yes |
| FO-T2 | Availability search and atomic hold/release (conditional updates) | FO-2 | yes |
| FO-T3 | Check-in, check-out, room assignment, room move | FO-3 | yes |
| FO-T4 | Guest profile CRUD, search by name (trigram), merge duplicates | FO-4 | yes |
| FO-T5 | Cancellation and no-show policy snapshot at booking | FO-7 | yes |
| FO-T6 | Group blocks and rooming lists | FO-5 | no |
| FO-T7 | Shifts and cash drawer | FO-8 | no |
| FO-T8 | Waitlist | FO-6 | no |

### Housekeeping and rooms (HK)
| Id | Task | Req | MVP |
|---|---|---|---|
| HK-T1 | Room status transitions (clean, dirty, inspected) and out-of-order periods | HK-1 | yes |
| HK-T2 | Daily task generation and assignment by section | HK-2 | yes |
| HK-T3 | Inspections with checklists | HK-3 | no |
| HK-T4 | Maintenance work orders | HK-4 | no |
| HK-T5 | Mobile housekeeping view (responsive web first) | HK-6 | no |
| HK-T6 | Lost and found | HK-5 | no |

### Revenue and distribution (RV)
| Id | Task | Req | MVP |
|---|---|---|---|
| RV-T1 | Rate plans, prices per date and occupancy, restrictions | RV-1 | yes |
| RV-T2 | Derived rates and packages | RV-2 | no |
| RV-T3 | Channel gateway port, mock channel, push availability and rates | RV-3 | no (yes if pilot depends on OTAs) |
| RV-T4 | Inbound bookings: raw store, idempotent import, mapping | RV-3 | no (same condition) |
| RV-T5 | Booking engine decision: build or integrate | RV-4 | no |
| RV-T6 | Pickup and forecast reports | RV-5 | no |

### Sales and catering (SC)
| Id | Task | Req | MVP |
|---|---|---|---|
| SC-T1 | Accounts, contacts, negotiated contracts | SC-1, SC-2 | no |
| SC-T2 | Group blocks with cutoff and attrition | SC-3 | no |
| SC-T3 | Events, function space with no overlap, BEO versions | SC-4 | no |

### Finance (FN)
| Id | Task | Req | MVP |
|---|---|---|---|
| FN-T1 | Folio and split billing windows | FN-1 | yes |
| FN-T2 | Append-only postings and reversals | FN-2 | yes |
| FN-T3 | Payments (cash, card token, transfer, SPEI) and payment gateway port | FN-3 | yes |
| FN-T4 | Night audit and business date rollover per property time zone | FN-4 | yes |
| FN-T5 | Invoice from folio, each posting invoiced once | FN-5 | yes |
| FN-T6 | Multi-currency and exchange rates (MXN base, USD) | FN-9 | yes |
| FN-T7 | Accounts receivable and city ledger | FN-6 | no |
| FN-T8 | Commissions | FN-7 | no |
| FN-T9 | GL journals and ERP export | FN-8 | no |

### Guest experience (GX)
| Id | Task | Req | MVP |
|---|---|---|---|
| GX-T1 | Message templates and notification port (email first) | GX-2 | no |
| GX-T2 | Digital pre-arrival check-in and registration form | GX-1 | no |
| GX-T3 | WhatsApp provider adapter | GX-2 | no |
| GX-T4 | Upsells and service requests | GX-3 | no |
| GX-T5 | Loyalty program | GX-4 | no |
| GX-T6 | Mobile keys | GX-5 | no |
| GX-T7 | Post-stay surveys | GX-6 | no |

### Enterprise and platform (PL)
| Id | Task | Req | MVP |
|---|---|---|---|
| PL-T1 | Tenant, property and group management API | PL-1 | yes |
| PL-T2 | Authentication, roles and permissions per property or group | PL-2 | yes |
| PL-T3 | Settings and feature flags | PL-3 | yes |
| PL-T4 | Audit log written by the application | PL-4 | yes |
| PL-T5 | OpenAPI v1 spec, Problem Details errors, idempotency keys | PL-5 | yes |
| PL-T6 | Webhooks with signing and retries | PL-6 | no |
| PL-T7 | Reporting read models | PL-8 | no |
| PL-T8 | GraphQL adapter | PL-7 | no |

## Open questions
1. Owners and estimates are not assigned yet.
2. Priority between channel manager and housekeeping for the pilot.
3. Confirm the proposed MVP scope with the product owner, and whether the pilot hotel depends on OTA bookings (moves RV-3 into the MVP).
