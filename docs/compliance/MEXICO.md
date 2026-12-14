# Mexico compliance

Status: draft from general knowledge, **not legal or tax advice**. Every item must be confirmed by a Mexican accountant
(contador) and a lawyer before production. Rules change and some vary by state.

## Tax and invoicing
- **CFDI 4.0** through a PAC. Types: ingreso, egreso (credit note), pago (payment complement), traslado, nómina (not used).
  Receiver fields: RFC, name, fiscal postal code, tax regime, CFDI use. See [integrations/CFDI-PAC.md](../integrations/CFDI-PAC.md).
- **Factura global** for sales to público en general when no invoice is requested.
- **IVA** 16%; 8% in the border zones. Stored as versioned tax rules with a zone per property.
- **ISH** (Impuesto Sobre Hospedaje): state lodging tax, roughly 2% to 5%, rules differ per state. Configurable per state and
  versioned by validity dates. **TBD:** itemisation on the invoice.
- **Local fees** (for example environmental or visitor charges in some destinations) as `tourism_fee_rule`.
- **Contabilidad electrónica**: catalogue, trial balance and journal XML exports for SAT.
- Each posting snapshots the tax rule and rate applied.

## Data protection (LFPDPPP)
- Privacy notice (aviso de privacidad) versions, consent per purpose, ARCO requests (acceso, rectificación, cancelación,
  oposición) with due dates.
- Sensitive and identity data encrypted; document images in restricted object storage.
- Retention and anonymisation jobs; do not delete data that fiscal law requires keeping.
- **TBD:** the law was reformed in 2025 and the supervising authority changed; confirm current obligations.

## Guest registration and tourism
- Registration of guests per stay, including nationality, origin and document.
- Foreign guests: migration data (FMM, visa) where required.
- Minors: accompanying adult and authorisation data where required.
- Reports to local authorities or tourism statistics, configurable per state.
- Property licences and registries (for example RNT) stored per property.
- **TBD:** which states and which exact forms.

## Consumer protection
- Prices shown in MXN with taxes included; clear cancellation and no-show terms; no hidden fees; Spanish terms (PROFECO).
- NOM-024-SCFI-2013 information requirements for online sales.
- NOM-151-SCFI-2016 preservation of electronic documents (hash and time-stamp from an accredited provider) for signed
  registration cards and electronic contracts.

## Payments
- PCI DSS scope kept small by tokenisation through the gateway.
- Anti-money-laundering limits on cash for certain operations (LFPIORPI); confirm applicability.

## Where each rule lives in the design
| Rule | Requirement id | Tables (planned) |
|---|---|---|
| CFDI | MX-1 to MX-4 | `compliance.cfdi_*`, `compliance.fiscal_profile` |
| Taxes | MX-5 | `compliance.tax_rule`, `tax_zone`, `tourism_fee_rule` |
| SAT catalogues | MX-6 | `compliance.sat_catalog_*` |
| Privacy | MX-7 | `compliance.consent`, `data_subject_request`, `retention_policy` |
| Guest registration | MX-8 | `compliance.guest_registration`, `foreign_guest_migration_data` |
| E-accounting | MX-9 | `compliance.sat_accounting_export` |
| Document preservation | MX-10 | `compliance.document_preservation` |

## Open questions
1. Name the accountant and lawyer who will validate these rules.
2. Which states first?
3. Who is the data controller (hotel or platform) and where is data hosted?
