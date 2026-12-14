# Contributing and local setup

Status: draft. The code skeleton does not exist yet (task FND-3), so build commands below are the intended ones.

## Prerequisites
- JDK 21
- Maven 3.9+
- Docker (PostgreSQL and RabbitMQ for local runs and Testcontainers)
- PostgreSQL client tools (`psql`) optional
- GitHub CLI `gh` for pull requests

## Repository layout (target)
```
pms-domain/                  pure Java, no framework imports
pms-application/             use cases and ports
pms-adapter-persistence/     JPA, Flyway migrations in src/main/resources/db/migration
pms-adapter-messaging/       RabbitMQ
pms-adapter-outbox/          outbox writer and relay
pms-adapter-web-rest/        OpenAPI spec, generated controllers, mappers
pms-adapter-web-graphql/     placeholder
pms-adapter-cfdi/            one sub-package per PAC provider
pms-adapter-payments/
pms-adapter-channels/
pms-adapter-notifications/
pms-bootstrap/               Spring Boot main and wiring
pms-architecture-tests/      ArchUnit and port contract tests
docs/                        this folder
```

## Local environment (intended)
```
docker compose up -d          # PostgreSQL 16 and RabbitMQ
mvn -q verify                 # build, tests, architecture tests
mvn -pl pms-bootstrap spring-boot:run
```
The Flyway migrations run automatically at startup. The application must connect as a non-owner database role, otherwise
row-level security is bypassed (see [ADR 0005](adr/0005-multi-tenancy-rls.md)).

## Working rules
1. Branch from `main`, use prefixes `feat/`, `fix/`, `docs/`, `chore/`.
2. Commit messages use conventional types (`feat`, `fix`, `docs`, `refactor`, `test`, `chore`).
3. One concern per pull request. Database migrations get their own pull request.
4. Never edit a merged Flyway migration. Add a new `V<n>__name.sql`.
5. New external dependency (broker, PAC, payment gateway, channel) goes behind a port with an in-memory adapter.
6. Domain and application code must not import Spring, JPA, RabbitMQ or vendor SDKs; ArchUnit enforces this.
7. Decisions that change architecture, scope or compliance behaviour get an ADR in `docs/adr/`.
8. Review checklist: [REVIEW.md](REVIEW.md).

## Secrets
Never commit secrets, PAC credentials, certificates (CSD files) or card data. Configuration refers to secrets by
reference (`secret_ref`) resolved from the environment or a secrets manager.

## Open questions
1. CI provider (GitHub Actions assumed).
2. Branch protection and required reviewers.
3. Code style tool (Spotless, Checkstyle).
