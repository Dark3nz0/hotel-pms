# API

Status: draft. The OpenAPI file is the source of truth and will live in
`pms-adapter-web-rest/src/main/resources/openapi/pms-v1.yaml` (not created yet).

## Style
- REST over HTTPS, JSON, contract-first ([ADR 0004](adr/0004-rest-contract-first-graphql-later.md)).
- Base path `/api/v1`. A breaking change means `/api/v2`.
- Server interfaces and DTOs are generated from the spec; controllers only map DTO to command, call an inbound port, and
  map the result back. No business logic.
- Errors follow RFC 7807 (`application/problem+json`) with a stable `code` field.
- Create operations accept an `Idempotency-Key` header (reservations, payments, charges). Key and response are stored in
  `platform.idempotency_key`.
- Authentication: OAuth2 / OIDC resource server. Tenant and property come from token claims.
- Pagination: cursor based, `limit` and `cursor` query parameters, response with `next_cursor`.
- Timestamps are ISO 8601 UTC. Stay dates are plain `YYYY-MM-DD` in the property's local calendar.
- Money is an object `{ "amount": "1234.50", "currency": "MXN" }` with the amount as a string.

## Planned resources (first release)
| Area | Resource | Notes |
|---|---|---|
| Platform | `/properties`, `/users`, `/roles`, `/settings` | tenant admin |
| Inventory | `/properties/{id}/room-types`, `/rooms`, `/availability` | availability is read-only search |
| Front office | `/reservations`, `/reservations/{id}/check-in`, `/check-out`, `/cancel` | state changes are action sub-resources |
| Guests | `/guests`, `/guests/{id}/documents`, `/consents` | sensitive fields masked by default |
| Folio | `/folios`, `/folios/{id}/postings`, `/payments` | postings are append-only; reversals are new postings |
| Invoicing | `/invoices`, `/invoices/{id}/cfdi`, `/cfdi/{uuid}/cancel` | stamping is asynchronous; poll status or use webhooks |
| Compliance | `/fiscal-profiles`, `/data-subject-requests` | ARCO requests |

## Webhooks (second release)
Events use the envelope from [ADR 0002](adr/0002-outbox-and-broker-port.md): `eventId`, `type`, `schemaVersion`, `tenantId`,
`aggregateId`, `occurredAt`, `payload`. Deliveries are signed and retried.

## GraphQL
Not implemented. A placeholder module `pms-adapter-web-graphql` reserves the place. When added it calls the same inbound
ports as REST, schema first, with depth and complexity limits.

## Open questions
1. Public partner API in v1 or internal only?
2. Authentication provider (Keycloak, Auth0, Entra ID, other)?
3. Rate limiting and API gateway choice.
