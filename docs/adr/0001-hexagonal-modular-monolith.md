# ADR 0001: Hexagonal architecture as a modular monolith

Status: accepted

## Context
The PMS must outlive its technology choices. The broker, database engine, CFDI provider, payment gateway and channel
managers may change. A small team cannot operate many microservices, and a PMS needs strongly consistent transactions
(for example no double booking).

## Decision
- One codebase and domain model, split into Maven modules: `pms-domain`, `pms-application`, adapter modules, and thin
  bootstrap modules (one per runtime container, see [ADR 0007](0007-container-per-component-bulkhead.md)).
- Dependencies point inward only. `pms-domain` depends on nothing; `pms-application` depends on `pms-domain`; adapters
  depend on application and domain; only the bootstrap modules see the adapters they wire.
- Inbound ports are use cases. Outbound ports are interfaces in domain language (repositories, event publisher, clock,
  CFDI, payments, channels, notifications). Adapters implement them.
- Add a port only where change is plausible or a test seam is needed. Do not wrap logging or JSON libraries.
- Package root `com.enzo.pms`; segments `..domain..`, `..application..`, `..adapter..` are fixed because ArchUnit rules use them.
- Boundaries are enforced by Maven module dependencies, Maven Enforcer (no Spring in `pms-domain`) and ArchUnit tests.
- Every port has an in-memory implementation and an abstract contract test that each adapter must pass.

## Alternatives considered
- Microservices from day one: more operations cost, distributed transactions for availability and billing.
- Layered Spring app with JPA entities as the domain: fastest start, but ties the domain to persistence and framework.

## Consequences
- Extra mapping code between domain, persistence and API models.
- Swapping a database, broker or provider means writing an adapter and passing its contract test.
- Capabilities (reservations, folio, inventory) can be split into services later along package boundaries.
