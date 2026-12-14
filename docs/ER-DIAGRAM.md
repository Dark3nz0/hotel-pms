# ER diagram

Status: draft. Only the `platform` schema exists (migration `V1__platform.sql`). Other schemas are planned and listed
below with their main tables. Full column proposals: the database design notes are summarised here and will move into
the migrations as they are written.

## Implemented: `platform` (V1)

```mermaid
erDiagram
    TENANT ||--o{ PROPERTY : owns
    TENANT ||--o{ APP_USER : has
    TENANT ||--o{ ROLE : defines
    TENANT ||--o{ PROPERTY_GROUP : has
    PROPERTY_GROUP ||--o{ PROPERTY_GROUP_MEMBER : contains
    PROPERTY ||--o{ PROPERTY_GROUP_MEMBER : belongs
    ROLE ||--o{ ROLE_PERMISSION : grants
    PERMISSION ||--o{ ROLE_PERMISSION : in
    APP_USER ||--o{ USER_PROPERTY_ROLE : holds
    ROLE ||--o{ USER_PROPERTY_ROLE : assigned
    PROPERTY ||--o{ USER_PROPERTY_ROLE : scope
    PROPERTY_GROUP ||--o{ USER_PROPERTY_ROLE : scope
    PROPERTY ||--o{ INTEGRATION_CONFIG : configures
    PROPERTY ||--o{ SEQUENCE_COUNTER : numbers
    PROPERTY ||--o{ BUSINESS_DATE_LOG : audits
    TENANT ||--o{ SETTING : has
    TENANT ||--o{ FEATURE_FLAG : has
    TENANT ||--o{ API_CLIENT : issues
    TENANT ||--o{ WEBHOOK_SUBSCRIPTION : has
    TENANT ||--o{ AUDIT_LOG : records
    TENANT ||--o{ IDEMPOTENCY_KEY : tracks
```

Rules:
- Every tenant table carries `tenant_id`, with row-level security on `app.tenant_id` ([ADR 0005](adr/0005-multi-tenancy-rls.md)).
- Foreign keys between tenant tables are composite `(tenant_id, id)` so a row cannot point at another tenant.
- `property.business_date` is the accounting day, advanced by night audit.

## Planned schemas

| Schema | Main tables | Planned migration |
|---|---|---|
| `inventory` | room_type, room, out_of_order, availability_daily, inventory_hold, sellable_item, package | V2 |
| `guest` | guest_profile, guest_contact, guest_document, company_profile, loyalty_*, communication_message | V2 |
| `revenue` | rate_plan, rate_price, rate_restriction, channel, channel_*_mapping, channel_booking_raw | V3 |
| `frontoffice` | reservation, reservation_room, reservation_night, reservation_guest, waitlist, shift | V4 |
| `finance` | folio, folio_window, folio_posting, transaction_code, payment, invoice, gl_*, night_audit_run | V5 |
| `compliance` | fiscal_profile, sat_catalog_*, cfdi_document, tax_rule, consent, data_subject_request, guest_registration | V6 |
| `messaging` | outbox, inbox, dead_letter | V7 |
| `housekeeping` | hk_task, hk_inspection, work_order, asset | V8 |
| `sales` | account, lead, group_block, event, space_booking, beo | V9 |

Key database rules for later migrations:
- `availability_daily` has a check so `sold + held + out_of_order` cannot exceed capacity; updates are conditional.
- Overlapping room assignments and function-space bookings use exclusion constraints on date ranges.
- Finance postings are append-only ([ADR 0003](adr/0003-postgresql-and-narrow-db-logic.md)).
- Money is `numeric(19,4)` with a currency code; stay dates are `date`, events are `timestamptz`.

## Open questions
1. Final column lists per table need review with hotel staff before each migration is written.
2. Database per tenant versus shared schema with RLS if a very large chain signs (shared schema assumed now).
