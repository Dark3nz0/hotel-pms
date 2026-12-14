# ADR 0002: Transactional outbox and a broker behind a port

Status: accepted

## Context
Many reactions follow a state change: channel sync, notifications, CFDI stamping, housekeeping tasks, webhooks. Publishing
to a broker inside a business transaction can lose or duplicate events. We start with RabbitMQ but may change broker.

## Decision
- Use cases write the aggregate and an `outbox` row in the same database transaction (`EventPublisher` port, outbox adapter).
- A relay reads unsent rows (`select ... for update skip locked`), publishes through `MessagePublisher`, and marks them sent.
- Consumers are idempotent. Processed event ids are stored in an `inbox` table per consumer group.
- Ports: `EventPublisher` (used by use cases), `MessagePublisher` (used by the relay), `MessageSubscriber` and
  `MessageHandler` (used by consumers). RabbitMQ is one adapter: topic exchange `pms.events`, routing key = event type,
  per-consumer queues with retry and dead-letter queues.
- Event envelope (broker neutral, CloudEvents-like): `eventId`, `type`, `schemaVersion`, `tenantId`, `aggregateType`,
  `aggregateId`, `occurredAt`, `correlationId`, `payload`.
- Event names are past-tense business facts (`reservation.created`, `invoice.stamped`). Published fields are never renamed
  or removed; add a new `schemaVersion`.
- Polling relay first; consider log-based capture only if latency matters.

## Alternatives considered
- Publish directly after commit: can lose events on crash.
- Full event sourcing: strong audit but heavy for billing corrections and reporting. Not used now.
- Kafka first: replay is useful, but heavier to operate. The port keeps this option open.

## Consequences
- Delivery is at least once; handlers must be idempotent.
- Small publish latency from polling.
- RabbitMQ has no replay. Keep outbox rows (archive, do not delete) if rebuildable projections are expected.
