# Integration: CFDI 4.0 through a PAC

Status: draft. **TBD:** the PAC provider has not been chosen.

## Purpose
Every sale to a guest must be invoiced as a CFDI stamped by a PAC (Proveedor Autorizado de Certificación) authorised by SAT.

## Port
`CfdiStampingPort`: `stamp(CfdiDocument)`, `cancel(CfdiCancelRequest)`, `status(uuid)`. Providers implement `CfdiProvider`
(adds `providerId()`). See [ADR 0006](../adr/0006-pluggable-providers.md).

## Flow
1. A folio closes or a guest asks for an invoice. The application builds an invoice from folio postings (each posting is
   invoiced once).
2. A `cfdi_document` row is created as `pending`; the event `invoice.requested` is written to the outbox.
3. A worker calls the provider, stores the XML and PDF in object storage with a SHA-256, and sets the SAT UUID and status.
4. Failures retry with backoff; the status and error are visible in the UI.
5. Cancellation uses reason codes 01 to 04, with a replacement UUID for reason 01, and tracks the receiver acceptance state.

## Data needed
Issuer RFC, legal name, tax regime, fiscal postal code and CSD certificate reference; receiver RFC, name, fiscal postal code,
tax regime and CFDI use; SAT product and unit keys per charge; tax object code; payment form and method (PUE or PPD).

## Rules
- A stamped CFDI is never edited. Corrections are credit notes, replacements or cancellations.
- Keep a snapshot of the receiver data in the CFDI row.
- Keep XML files for the legal retention period (**TBD:** confirm with the accountant).
- Never commit CSD files or PAC credentials; reference them with `secret_ref`.

## Open questions
1. Which PAC (price, sandbox quality, API, support in Spanish)?
2. Who owns issuer certificates: the hotel or the platform?
3. Is the guest self-service invoice portal in v1?
