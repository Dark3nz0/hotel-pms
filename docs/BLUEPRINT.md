# Blueprint: requirements by capability

Status: draft. Requirement ids (`FO-`, `HK-`, `RV-`, `SC-`, `FN-`, `GX-`, `PL-`, `MX-`) are stable so tasks, tests and ADRs can
refer to them. Priority: **M** = MVP, **S** = second release, **L** = later. Unknowns are marked **TBD**.

## Front office (FO)
| Id | Requirement | Pri |
|---|---|---|
| FO-1 | Create, modify and cancel individual reservations with multiple rooms | M |
| FO-2 | Availability search per property, room type and date range, no overbooking | M |
| FO-3 | Check-in, check-out, room assignment and room moves | M |
| FO-4 | Guest profiles with preferences, merge of duplicates | M |
| FO-5 | Group and block reservations, rooming lists | S |
| FO-6 | Waitlist | L |
| FO-7 | Cancellation and no-show policies applied from a snapshot taken at booking | M |
| FO-8 | Shift and cash drawer handling | S |

## Housekeeping and rooms (HK)
| Id | Requirement | Pri |
|---|---|---|
| HK-1 | Room status (clean, dirty, inspected, out of order, out of service) | M |
| HK-2 | Daily task generation and assignment by section | M |
| HK-3 | Inspections with checklists | S |
| HK-4 | Maintenance work orders | S |
| HK-5 | Lost and found | L |
| HK-6 | Mobile housekeeping app | S |

## Revenue and distribution (RV)
| Id | Requirement | Pri |
|---|---|---|
| RV-1 | Rate plans, seasons, restrictions (closed, CTA, CTD, min and max stay) | M |
| RV-2 | Derived rates and packages | S |
| RV-3 | Channel manager: push availability and rates, pull bookings, idempotent imports | S |
| RV-4 | Booking engine for direct bookings | S (**TBD** build or integrate) |
| RV-5 | Pickup and forecast reports | S |
| RV-6 | Integration with a third-party revenue management system | L |

## Sales and catering (SC)
| Id | Requirement | Pri |
|---|---|---|
| SC-1 | Accounts, contacts, leads and opportunities | L |
| SC-2 | Negotiated contracts and corporate rates | S |
| SC-3 | Group blocks with cutoff and attrition | S |
| SC-4 | Events, function space booking without overlap, BEOs with versions | L |

## Finance (FN)
| Id | Requirement | Pri |
|---|---|---|
| FN-1 | Folios with split billing windows | M |
| FN-2 | Append-only postings; corrections as reversal entries | M |
| FN-3 | Payments: cash, card (tokenised), transfer, SPEI | M |
| FN-4 | Night audit with business date rollover per property time zone | M |
| FN-5 | Invoicing from folios, one charge invoiced exactly once | M |
| FN-6 | Accounts receivable and city ledger | S |
| FN-7 | Commissions for agents and OTAs | S |
| FN-8 | General ledger journals and ERP export | S |
| FN-9 | Multi-currency with recorded exchange rates (MXN base, USD) | M |

## Guest experience (GX)
| Id | Requirement | Pri |
|---|---|---|
| GX-1 | Pre-arrival digital check-in and registration form | S |
| GX-2 | Messaging by email and WhatsApp with templates | S |
| GX-3 | Upsells and service requests | L |
| GX-4 | Loyalty program | L |
| GX-5 | Mobile keys | L |
| GX-6 | Post-stay surveys | L |

## Enterprise and platform (PL)
| Id | Requirement | Pri |
|---|---|---|
| PL-1 | Multi-tenant, multi-property, property groups | M |
| PL-2 | Roles and permissions per property or group | M |
| PL-3 | Settings and feature flags per tenant and property | M |
| PL-4 | Audit log of changes | M |
| PL-5 | Public REST API with OpenAPI, idempotency keys | M |
| PL-6 | Webhooks | S |
| PL-7 | GraphQL API | L |
| PL-8 | Reporting read models | S |

## Mexico compliance (MX)
| Id | Requirement | Pri |
|---|---|---|
| MX-1 | CFDI 4.0 stamping through a PAC, with retry and status tracking | M |
| MX-2 | CFDI cancellation (motivos 01 to 04) and replacement | M |
| MX-3 | Complemento de pago for deferred payments | S |
| MX-4 | Factura global for público en general | M |
| MX-5 | IVA 16% and border 8%, ISH per state, versioned tax rules | M |
| MX-6 | SAT catalogues loaded as versioned data | M |
| MX-7 | LFPDPPP: privacy notices, consents, ARCO requests, retention | M |
| MX-8 | Guest registration, foreign guest and minor data | M |
| MX-9 | Electronic accounting export for SAT | S |
| MX-10 | NOM-151 style preservation of signed documents | S |

Details and sources of the rules: [compliance/MEXICO.md](compliance/MEXICO.md).

## Open questions
1. Confirm the MVP cut (the M column above) with the product owner.
2. Which Mexican states does the first customer operate in? Drives ISH rules and registration formats.
3. Is a mobile app required, or is a responsive web UI enough?
