# ADR 0008: The requirements are executable (black-box conformance suite)

Status: accepted. Pattern borrowed from the conformance suite of the rocket-league-stats project.

## Context
The architecture ([ADR 0001](0001-hexagonal-modular-monolith.md)) lets us swap databases, brokers and providers, and the
bootstrap modules may even be rewritten. A written requirement does not prove a new implementation behaves the same.
Port contract tests prove an adapter honours a port, but not that the whole system honours the business rules (no
overbooking, tenant isolation, append-only postings, one invoice per charge, tax rules).

## Decision
- Behaviour is described as Gherkin scenarios in `conformance/features`, expressed only through HTTP calls and JSON assertions.
- The runner is black-box: it needs only `BASE_URL`. It is written once in Python (`behave`) with a deliberately small step
  vocabulary that can be ported to another Gherkin runner. It does not touch the database.
- Scenarios are tagged with requirement ids from `docs/BLUEPRINT.md` (`@FO-2`, `@MX-5`).
- Scenarios are isolated: each creates its own tenant or property, uses a unique name prefix and its own date window, so
  they run on a non-empty database.
- Extra steps cover what a PMS needs: request headers (idempotency keys), bearer tokens, polling for outbox-driven work,
  parallel requests for races, and a controllable clock for night audit.
- Setup that needs privilege (tenants with tokens, the clock, later the mock PAC) uses a **testkit** module and Spring profile.
  The module is compiled into the application only with the Maven profile `-Ptestkit`, refuses to start with a production
  profile, and no other code may depend on it (ArchUnit). Tokens in the testkit are opaque and in memory; production
  authentication is separate (FND-8).
- Scenarios start as `@wip` (specified, skipped). A capability is "done" when its `@wip` tag is removed and the scenarios pass.
- CI runs a dry run on every pull request (all scenarios parse, all steps are defined), then builds the application with
  the testkit, starts it and runs every scenario that is not `@wip`. The CI check is named `conformance` and is required by
  the branch ruleset. Once a container image exists the same suite runs against a throwaway compose stack (`run_isolated.sh`).
- Compliance scenarios use the mock PAC and define their own tax rates. Real PAC sandbox checks are a separate suite.

## Alternatives considered
- Cucumber-JVM or JUnit next to the Java code: couples the tests to the stack we may leave.
- Contract tests only (OpenAPI lint, Schemathesis): catch shape drift, not business rules. We still lint the spec (ADR 0004).
- Only unit and port contract tests: do not exercise tenancy, async flows or concurrency end to end.

## Consequences
- A second toolchain (Python) lives in the repository.
- The suite is slower than unit tests, so it covers business rules, not every input combination.
- The testkit is a risk if misconfigured; it is kept out of production builds, and deployment checks must assert the profile is off.
- The mock PAC can drift from the real one; it proves our behaviour, not SAT acceptance.
