# System overview

Status: draft. Items marked **TBD** need a product decision (collected in the "Open questions" section).

## What this is
A hotel Property Management System (PMS) built for hotels in Mexico only. It covers the capabilities of mainstream PMSs
(OPERA Cloud, Mews, Apaleo, Cloudbeds, RoomRaccoon) and adds native Mexican tax and compliance support (CFDI 4.0,
IVA, state lodging tax ISH, privacy law, guest registration).

## Capabilities in scope
Same seven areas used in the market comparison, plus Mexico compliance:

| Area | Spanish term | Covers |
|---|---|---|
| Front office | Recepción | reservations, check-in/out, room assignment, folios, guest profiles |
| Housekeeping and rooms | Ama de llaves / Habitaciones | room status, tasks, inspections, maintenance |
| Revenue and distribution | Gestión de ingresos y distribución | rate plans, restrictions, channel manager, booking engine, forecasting |
| Sales and catering | Ventas y banquetes | accounts, group blocks, events, BEOs |
| Finance | Finanzas | night audit, folio postings, payments, invoicing, A/R, GL export |
| Guest experience | Experiencia del huésped | digital check-in, messaging, loyalty, upsells, surveys |
| Enterprise and platform | Plataforma y soluciones empresariales | multi-property, roles, API, integrations, audit |
| Mexico compliance | Cumplimiento | CFDI 4.0, taxes, LFPDPPP, guest registration, e-accounting |

Detailed requirements per area: [BLUEPRINT.md](BLUEPRINT.md). Compliance detail: [compliance/MEXICO.md](compliance/MEXICO.md).

## Architecture in one page
- **Style:** hexagonal (ports and adapters), modular monolith. See [ADR 0001](adr/0001-hexagonal-modular-monolith.md).
- **Stack:** Java 21, Spring Boot 3.x, PostgreSQL, RabbitMQ, REST with OpenAPI. GraphQL is planned, not built
  ([ADR 0004](adr/0004-rest-contract-first-graphql-later.md)).
- **Events:** transactional outbox, RabbitMQ behind a broker port ([ADR 0002](adr/0002-outbox-and-broker-port.md)).
- **Database:** PostgreSQL, schemas per area, tenant isolation with row-level security
  ([ADR 0003](adr/0003-postgresql-and-narrow-db-logic.md), [ADR 0005](adr/0005-multi-tenancy-rls.md)).
- **Deployment:** one container per component (API, outbox relay, CFDI, channels, notifications, night audit) for bulkhead
  isolation ([ADR 0007](adr/0007-container-per-component-bulkhead.md)).
- **Providers:** CFDI PAC, payments, channel managers and notifications are pluggable
  ([ADR 0006](adr/0006-pluggable-providers.md)).

```
            REST (OpenAPI)        GraphQL (later)
                   \                  /
                    v                v
              +---------------------------+
   inbound -> |   application: use cases  |
   ports      |   (ports in / ports out)  |
              +---------------------------+
                    |   domain (pure Java)
                    v
   outbound ports -> adapters: PostgreSQL, RabbitMQ outbox relay,
                     CFDI PAC, payments, channels, notifications
```

## Modules
`pms-domain`, `pms-application`, `pms-adapter-persistence`, `pms-adapter-messaging`, `pms-adapter-outbox`,
`pms-adapter-web-rest`, `pms-adapter-web-graphql` (placeholder), `pms-adapter-cfdi`, `pms-adapter-payments`,
`pms-adapter-channels`, `pms-adapter-notifications`, one bootstrap module per container (`pms-app-api`,
`pms-worker-outbox`, `pms-worker-cfdi`, `pms-worker-channels`, `pms-worker-notifications`, `pms-worker-night-audit`),
`pms-architecture-tests`.
Package root: `com.enzo.pms`. Dependency rules are in [ADR 0001](adr/0001-hexagonal-modular-monolith.md).

## Runtime containers (bulkhead)
```
 internet --> [pms-api] ----------+
                                  v
                      [postgres]  [rabbitmq]
                         ^   ^        ^   ^   ^   ^
   [pms-worker-outbox] --+   |        |   |   |   |
   [pms-worker-cfdi] --------+--------+   |   |   |  --> PAC (external)
   [pms-worker-channels] ----+------------+   |   |  --> OTAs (external)
   [pms-worker-notifications] ---------------+   |  --> email / WhatsApp
   [pms-worker-night-audit] ---------------------+
```
Each container has its own image, resource limits, database role and pool, queues, timeouts and circuit breakers. A failure
in one worker (for example the PAC is down) does not stop the API. Details in [ADR 0007](adr/0007-container-per-component-bulkhead.md).

## Out of scope for v1
- Operations outside Mexico (other tax regimes, other languages beyond Spanish and English).
- Native flight, car rental and tour booking. These need an external layer; integrations are possible later.
- Native POS. POS systems integrate through ports and post charges to folios (**TBD**: build or buy).
- Revenue management algorithms. Start with rules and integrate a third-party RMS (**TBD**).

## Open questions
1. Target hotel size for the first customers (independent 20 to 150 rooms, or chains)? Drives multi-property depth.
2. SaaS multi-tenant or single-tenant installs per customer? The schema is multi-tenant ready either way.
3. First customer or pilot property, and its current PMS (migration needs)?
4. Which PAC provider first for CFDI stamping?
5. Build a booking engine and channel manager, or integrate existing ones first?
6. Team size and target date for an MVP.
7. Helm or Kustomize for the Kubernetes manifests (platform is Kubernetes, cloud-agnostic; see ADR 0007).
