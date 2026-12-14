# ADR 0003: PostgreSQL, with database logic limited to a short exception list

Status: accepted (decided by the product owner: allow narrow triggers)

## Context
The database engine is unlikely to change, but business rules should stay testable and portable. Some finance invariants are
safer when the database itself refuses violations.

## Decision
- PostgreSQL 15 or newer. Schemas per area (`platform`, `inventory`, `guest`, `frontoffice`, `housekeeping`, `revenue`,
  `sales`, `finance`, `compliance`, `messaging`). Plain SQL Flyway migrations, numbered `V<n>__name.sql`, never edited
  after merge.
- Business rules live in application code. Prefer constraints and views over procedural code.
- **No stored procedures or functions** for business logic.
- **Allowed exceptions** (each must stay on this list):
  | What | Why | Plan if the engine changes |
  |---|---|---|
  | Trigger blocking `update` and `delete` on `finance.folio_posting` | postings are append-only | enforce in code and with revoked privileges |
  | Constraint trigger checking that a GL journal balances (`sum(debit) = sum(credit)`) | accounting integrity | check in code at write time |
  | `EXCLUDE USING gist` on date ranges (room assignment, out of order, function space) and `btree_gist` extension | prevent overlaps under concurrency | check in the service with locking |
  | Row-level security policies on `tenant_id` ([ADR 0005](0005-multi-tenancy-rls.md)) | tenant isolation in depth | filter in repositories |
- `V1__platform.sql` contains no functions or triggers.
- Money is `numeric(19,4)` with a currency code; ids are application-generated UUIDs; no enum types (use text and checks).

## Alternatives considered
- No database logic at all: more portable but relies on application discipline for append-only finance data.
- Heavy use of procedures: hard to version and test, ties data to one engine.

## Consequences
- New functions, procedures or triggers outside the list need a new ADR.
- Reviewers check migrations against this list ([REVIEW.md](../REVIEW.md)).
