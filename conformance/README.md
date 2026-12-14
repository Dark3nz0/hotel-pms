# Conformance suite

Black-box behaviour tests for **any** implementation of the hotel PMS API. It only needs a URL. Design: [ADR 0008](../docs/adr/0008-executable-conformance-suite.md).

```sh
cd conformance
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
behave --dry-run features                                  # parse every scenario, check every step is defined (CI runs this)
BASE_URL=http://localhost:8080 behave features             # against a running system (the suite WRITES test data there)
BASE_URL=http://localhost:8080 RUN_WIP=1 behave features   # also run scenarios still tagged @wip
BASE_URL=http://localhost:8080 behave features --tags=@FN-2
./run_isolated.sh                                          # throwaway stack on its own ports, removed afterwards (needs the pms-api service)
```

## Status
The `smoke` and `testkit` features run in CI against the real application. All business scenarios are tagged `@wip`: they describe the intended behaviour but the API does not exist yet. When a capability is
implemented, remove `@wip` from its feature in the same pull request. Paths and payloads are **proposals** until the OpenAPI
spec (`pms-v1.yaml`) exists; align them then.

## Rules for the suite
- Only HTTP and JSON. No database access, no knowledge of the implementation language.
- Every scenario creates its own tenant or property and uses `{{uid}}`-prefixed names and its own far-future date window
  (`{{day}}`, `{{day+N}}`, `{{day-N}}`), so reruns and shared databases are safe.
- Tags are requirement ids from [`docs/BLUEPRINT.md`](../docs/BLUEPRINT.md) (`@FO-2`, `@FN-5`, `@MX-5`). A new rule gets an id there first.
- New behaviour starts as a scenario; a bug gets a scenario before the fix.
- Tax rates in scenarios are defined by the scenario itself, never the real legal rates, so tests do not break when rates change.
- Mexican compliance scenarios run against the **mock PAC**. They prove our behaviour, not SAT acceptance; real PAC sandbox checks are a separate, smaller suite.

## Environment
| Variable | Meaning |
|---|---|
| `BASE_URL` | system under test, default `http://localhost:8080` |
| `RUN_WIP=1` | run scenarios tagged `@wip` |
| `AUTH_ON=1` | run scenarios tagged `@auth` (server with authentication on) |

The system must run with the **testkit profile** for setup that needs privileged access: throw-away tenants with
ready-to-use opaque tokens (`POST /test/tenants`, `POST /test/tenants/{id}/users`, `GET /test/whoami`) and the controllable
clock (`GET/POST/DELETE /test/clock`). The mock PAC will join it with the CFDI port (task MX-T1).

```sh
./mvnw -Ptestkit -DskipTests package
java -jar pms-app-api/target/pms-app-api-*-exec.jar --spring.profiles.active=testkit --server.port=18080
BASE_URL=http://localhost:18080 behave conformance/features
```

Safety: the testkit module is compiled into the application only with `-Ptestkit`, so normal builds and production images do
not contain it. It also refuses to start together with a `prod` or `production` profile, logs a loud warning, and ArchUnit
forbids any other code from depending on it. `features/testkit.feature` proves the kit itself.

## Step vocabulary (port this to use another Gherkin runner)
| Step | Meaning |
|---|---|
| `I send <METHOD> to "<path>"` / `... with JSON` + docstring | HTTP call. `{{name}}` is replaced by remembered values, `{{run}}` by the run id, `{{uid}}` by an id unique to the scenario, `{{day}}`, `{{day+N}}`, `{{day-N}}` by dates in the scenario's window |
| `I set the header "<h>" to "<v>"` / `I clear the header "<h>"` | headers for later calls (for example `Idempotency-Key`) |
| `I use the bearer token "<t>"` | `Authorization` header |
| `the response status is <n>` | status code |
| `the response header "<h>" is present` | header exists |
| `the JSON at "<jsonpath>" equals <json literal>` | first match equals the value (`"text"`, `3`, `true`). Money is a string, so decimals compare exactly |
| `... is null`, `... exists`, `... does not exist` | presence |
| `... has <n> items`, `... is at least <n>`, `... contains <value>` | counts and membership |
| `I remember the JSON at "<jsonpath>" as "<name>"` | store a value for later steps |
| `within <n> seconds GET "<path>" has the JSON at "<jsonpath>" equal to <literal>` | polls work done through the outbox (CFDI stamping, channel sync) |
| `I send <n> parallel <METHOD> requests to "<path>" with JSON` | fires the same request at once, for races such as overbooking |
| `exactly <n> of the parallel responses have status <s>` | counts outcomes of the parallel call |
| `I remember the JSON at "<jsonpath>" of the parallel response with status <s> as "<name>"` | keep a value from the winner |
| `the test clock is set to "<instant>"` | test profile only; drives night audit and business date |

JSONPath filters follow jsonpath-ng: `$[?(@.name=='x' & @.kind=='LOGO')]`.

`features/steps/domain_steps.py` holds the setup steps (a property with N rooms, a checked-in guest, tax rules). They use the
same public API and are the part to update when the OpenAPI spec lands.
