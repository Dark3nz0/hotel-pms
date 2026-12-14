# Roadmap

Status: draft. Dates are **TBD** until team size and MVP date are decided.

## Phase 0: foundations
- Maven multi-module skeleton, ArchUnit rules, CI.
- Flyway V1 `platform` schema (done, see PR "Flyway V1 platform schema").
- Docs and ADRs (this folder).
- Container per component with bulkhead limits ([ADR 0007](adr/0007-container-per-component-bulkhead.md)): API and outbox
  relay first, workers added as their capability lands.
- Exit: build passes in CI; architecture tests enforce module boundaries.

## Phase 1: core stay flow (MVP)
- Inventory and guests (V2), rates (V3), front office (V4).
- Create, change and cancel reservations; availability without overbooking; check-in and check-out.
- Outbox and RabbitMQ publisher with contract tests and an in-memory adapter.
- Exit: a property can take a booking and check a guest in and out through the API.

## Phase 2: money and Mexican compliance (MVP)
- Finance (V5): folios, postings, payments, night audit.
- Compliance (V6): fiscal profiles, SAT catalogues, tax rules (IVA zones, ISH per state), CFDI 4.0 stamping, cancellation,
  factura global.
- First PAC adapter plus a mock provider.
- Exit: a stay produces a valid, stamped CFDI in the PAC sandbox.

## Phase 3: operations
- Housekeeping and maintenance (V8).
- Privacy tooling (consents, ARCO requests, retention) and guest registration.
- Reporting read models.

## Phase 4: distribution and sales
- Channel manager adapters, booking engine decision, group blocks.
- Sales and catering (V9).
- Webhooks.

## Phase 5: experience and extras
- Digital check-in, messaging, loyalty, mobile keys.
- GraphQL adapter.
- Third-party revenue management integration.

## How this document is kept honest
- Each phase links to task ids in [TASKS.md](TASKS.md); a phase is done only when its exit line is demonstrated.
- Decisions that change scope get an ADR.

## Open questions
1. MVP target date and team size.
2. First pilot property and its go-live constraints.
3. Which phase-4 items can move earlier if the pilot needs them (for example channel manager).
