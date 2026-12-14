# ADR 0006: Pluggable providers for CFDI, payments, channels and notifications

Status: accepted

## Context
Mexico has many PACs, payment acquirers and channel connections, and customers differ. We must not hard-wire one vendor.

## Decision
- Each external capability is a port in `pms-application` (`CfdiStampingPort`, `PaymentGatewayPort`, `ChannelGatewayPort`,
  `NotificationPort`) plus `LodgingTaxPolicy` for state tax rules.
- Each provider is an adapter with a unique `providerId` (for example `mock`, and later the chosen PAC).
- A registry resolves the provider from configuration, per tenant or property when needed. Choice and secret references are
  stored in `platform.integration_config`; secrets themselves live in a secrets manager.
- Adapters are switched with `@ConditionalOnProperty` or per-tenant settings, only in adapter auto-configuration or
  the bootstrap modules.
- Every port ships a `mock` or in-memory provider for tests, local runs and demos.
- Provider-neutral documents in the core (for example `CfdiDocument`); the CFDI 4.0 XML mapping lives inside the adapter.
- Tax rates, SAT codes and ISH rules are data, versioned by validity dates, never constants.

## Alternatives considered
- One vendor SDK used directly in services: fastest, but locks us in.

## Consequences
- Each provider needs mapping code and contract tests.
- Behaviour differences between providers (rate limits, error codes) are normalised in the adapter.
