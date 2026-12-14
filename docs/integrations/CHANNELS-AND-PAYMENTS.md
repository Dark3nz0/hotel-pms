# Integration: channels and payments

Status: draft. All provider choices are **TBD**.

## Channel manager and OTAs
Port: `ChannelGatewayPort` with `pushAvailability`, `pushRates`, `pullBookings`.
- Raw inbound bookings are stored in `revenue.channel_booking_raw` with a unique `(channel_id, external_booking_id)` so
  imports are idempotent.
- Mapping tables translate internal room types and rate plans to external codes per channel and property.
- Sync jobs record attempts and errors; a reconciliation job compares our availability with each channel.
- **Open:** build our own channel manager or integrate an existing one (Mews and Cloudbeds users often rely on partners).
  Decide before phase 4 ([ROADMAP.md](../ROADMAP.md)).

## Payments
Port: `PaymentGatewayPort` with `authorize`, `capture`, `refund`.
- Store gateway tokens only; never full card numbers or CVV. This keeps PCI DSS scope small.
- Methods expected in Mexico: card (including meses sin intereses), SPEI transfer, cash, OXXO (later).
- Each payment records the SAT payment form code for invoicing.
- **Open:** which acquirer or gateway, and whether the platform or the hotel holds the merchant account.

## Notifications
Port: `NotificationPort`. Channels: email, WhatsApp, SMS. Templates per language in `guest.message_template`.
**Open:** WhatsApp Business provider.

## Other integrations (later)
POS (post charges to folios), door locks and mobile keys, telephony, revenue management systems, accounting and ERP export.
