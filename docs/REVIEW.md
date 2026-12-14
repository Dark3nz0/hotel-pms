# Review checklist

Use this for every pull request. Tick what applies; explain what is skipped.

## Architecture
- [ ] Dependencies point inward only (adapter to application to domain).
- [ ] No Spring, JPA, RabbitMQ or vendor types in `pms-domain` or `pms-application`.
- [ ] Any new external dependency sits behind a port, with an in-memory adapter and a contract test.
- [ ] Controllers contain no business logic; DTOs do not reach the application layer.
- [ ] A new event follows the envelope and versioning rules ([ADR 0002](adr/0002-outbox-and-broker-port.md)).

## Containers and bulkheads
- [ ] New runtime component has its own bootstrap module, Dockerfile and compose service with resource limits.
- [ ] It uses its own database role, pool size and queues; it never shares the API pool.
- [ ] External calls have timeouts, retries with backoff and a circuit breaker.
- [ ] The API does not call workers synchronously; work goes through the outbox.
- [ ] Only `pms-api` is exposed; workers and infrastructure stay on internal networks.

## Database
- [ ] New migration is a new numbered file; no edits to merged files.
- [ ] Tenant tables have `tenant_id`, RLS policy and composite foreign keys.
- [ ] Money is `numeric(19,4)` with currency; no floating point.
- [ ] No new function, procedure or trigger unless listed in [ADR 0003](adr/0003-postgresql-and-narrow-db-logic.md).
- [ ] Indexes exist for new foreign keys and the main query paths.
- [ ] Migration applied on a clean database and on the previous schema.

## Finance and compliance
- [ ] Postings are append-only; corrections are reversals.
- [ ] Tax rates and SAT codes are data, not constants.
- [ ] Stamped CFDI data is never edited; corrections use credit notes, replacement or cancellation.
- [ ] Personal data fields are classified, encrypted if sensitive, and covered by retention rules.
- [ ] No secrets, certificates or card data in code, config or logs.

## API
- [ ] OpenAPI updated first; breaking changes bump the version.
- [ ] Create operations accept `Idempotency-Key`.
- [ ] Errors use Problem Details with stable codes.

## Tests and docs
- [ ] New or changed behaviour has a conformance scenario tagged with its requirement id; `@wip` removed when it passes.
- [ ] Unit tests for domain rules; contract tests for ports; integration test with Testcontainers where a database or broker is involved.
- [ ] ArchUnit tests still pass.
- [ ] Docs and ADRs updated when behaviour or decisions change.
