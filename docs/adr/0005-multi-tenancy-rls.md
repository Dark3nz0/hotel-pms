# ADR 0005: Multi-tenancy with a shared schema and row-level security

Status: accepted (initial choice; revisit for very large chains)

## Context
The PMS may serve several customers (tenants), each with one or more properties. We need strong isolation without a database
per customer at the start.

## Decision
- Every business table has `tenant_id`; property-level tables also have `property_id`.
- Row-level security is enabled on every tenant table with a policy on `app.tenant_id`.
  The application sets it per transaction: `select set_config('app.tenant_id', '<uuid>', true)`.
- The application connects as a non-owner role. Table owners bypass RLS, so migrations use a different role.
- Foreign keys between tenant tables are composite `(tenant_id, id)`, so a row cannot reference another tenant's row.
- Access inside a tenant is controlled by roles and permissions per property or property group
  (`platform.user_property_role`).
- Keep repositories filtering by tenant as well; RLS is defence in depth, not the only control.

## Alternatives considered
- Database or schema per tenant: stronger isolation, more operations work (migrations, connections, backups).
- Application-only filtering: one missed `where` leaks data.

## Consequences
- A test in CI must prove cross-tenant reads return nothing (task DB-9).
- Background jobs must set the tenant before touching data.
- Cross-tenant reporting needs a separate privileged role and path.
