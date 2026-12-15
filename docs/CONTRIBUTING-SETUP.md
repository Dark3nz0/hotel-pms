# Contributing and local setup

Status: draft. The code skeleton does not exist yet (task FND-3), so build commands below are the intended ones.

## Prerequisites
- JDK 21 or newer (the build targets Java 21)
- Maven is optional: use the wrapper `./mvnw`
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
pms-app-api/                 bootstrap for the API container
pms-worker-outbox/           bootstrap for the outbox relay container
pms-worker-cfdi/             bootstrap for the CFDI worker container
pms-worker-channels/         bootstrap for the channel worker container
pms-worker-notifications/    bootstrap for the notification worker container
pms-worker-night-audit/      bootstrap for the night audit container
docker/<component>/          one Dockerfile per container
docker-compose.yml           local and CI environment
pms-architecture-tests/      ArchUnit and port contract tests
conformance/                 black-box behaviour suite (Python, behave)
docs/                        this folder
```

## Local environment (intended)
```
cp .env.example .env                       # first time only; .env is git-ignored
docker compose up -d postgres rabbitmq     # infrastructure only (PostgreSQL on host port 5433, RabbitMQ UI on 15672)
./mvnw verify                              # build, tests, architecture tests (the Maven wrapper downloads Maven)
./mvnw -pl pms-app-api -am spring-boot:run # run the API from the command line; health at http://localhost:8080/actuator/health
docker compose up --build                  # full stack, one container per component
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
8. A new runtime component gets its own bootstrap module, Dockerfile, compose service with CPU and memory limits, its own
   database role and queues ([ADR 0007](adr/0007-container-per-component-bulkhead.md)).
9. New behaviour starts as a scenario in `conformance/features`, tagged with its requirement id; remove `@wip` when it
   passes ([ADR 0008](adr/0008-executable-conformance-suite.md)).
10. Review checklist: [REVIEW.md](REVIEW.md).

## Secrets
Never commit secrets, PAC credentials, certificates (CSD files) or card data. Configuration refers to secrets by
reference (`secret_ref`) resolved from the environment or a secrets manager.

## Open questions
1. CI provider (GitHub Actions assumed).
   Production target is Kubernetes without cloud lock-in, Kustomize manifests, images on GitHub Container Registry (see ADR 0007).
2. Branch protection and required reviewers.
3. Code style tool (Spotless, Checkstyle).
