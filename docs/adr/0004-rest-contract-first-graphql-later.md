# ADR 0004: REST contract-first with OpenAPI; GraphQL designed for, not built

Status: accepted

## Context
Partners and the web UI need a stable API. A GraphQL API is wanted later for flexible reads, but not now.

## Decision
- The OpenAPI file is the source of truth (`pms-adapter-web-rest/src/main/resources/openapi/pms-v1.yaml`).
  Server interfaces and DTOs are generated; controllers implement them.
- Controllers map DTO to command, call an inbound port, map the result back. DTOs never reach application or domain.
- Version in the path (`/api/v1`). Errors as RFC 7807 Problem Details. `Idempotency-Key` on create operations.
- CI lints the spec and fails on breaking changes.
- GraphQL: keep an empty `pms-adapter-web-graphql` module. To make it cheap later:
  - inbound ports carry no HTTP concepts;
  - commands (state changes) and queries (read-only views) are separate;
  - pagination types are neutral (cursor based) and map to both REST and GraphQL.
- When built, GraphQL is schema first, calls the same ports, uses DataLoader batching and depth and complexity limits.
- REST and GraphQL never call each other.

## Alternatives considered
- Code-first REST (annotations generate the spec): spec drifts and is a by-product.
- GraphQL only: harder for partner integrations and caching in the hotel ecosystem.

## Consequences
- Spec changes are reviewed before code.
- A little discipline now (neutral ports, command/query split) keeps the GraphQL door open.
