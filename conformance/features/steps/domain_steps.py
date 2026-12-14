"""Setup and domain steps. They only use the public HTTP API, like every other step.

IMPORTANT: paths and payloads here are proposals. They must be aligned with pms-v1.yaml once the OpenAPI spec exists.
Setup that needs privileged access (creating tenants and their tokens, the clock, the mock PAC) assumes the system runs
with the test profile; see conformance/README.md.
"""
from datetime import date, timedelta

from behave import given, when, then

from http_steps import _expand, _matches, _send


def _api(context, method, path, body=None, expect=(200, 201, 202)):
    """Calls the API for scenario setup and fails loudly if the setup itself fails."""
    import json as _json
    payload = _json.dumps(body) if body is not None else None
    response = _send(context, method, path, payload)
    assert response.status_code in expect, (
        f"setup call {method} {path} returned {response.status_code}: {response.text[:400]}")
    return context.json


def _create_property_with_room_type(context, code, rooms, start, nights):
    prop = _api(context, "POST", "/api/v1/properties", {
        "code": f"{context.uid}-P", "name": f"Hotel {context.uid}",
        "timeZone": "America/Mexico_City", "stateCode": "CDMX"})
    context.vars["property"] = prop["id"]
    room_type = _api(context, "POST", f"/api/v1/properties/{prop['id']}/room-types", {
        "code": _expand(context, code), "name": "Standard", "maxAdults": 2, "maxOccupancy": 3, "baseCapacity": 2})
    context.vars["room_type"] = room_type["id"]
    for number in range(1, rooms + 1):
        _api(context, "POST", f"/api/v1/properties/{prop['id']}/rooms",
             {"roomTypeId": room_type["id"], "number": str(100 + number)})
    _api(context, "PUT", f"/api/v1/properties/{prop['id']}/availability", {
        "roomTypeId": room_type["id"], "from": _expand(context, start), "nights": nights, "total": rooms})


# ------------------------------------------------------------------ platform

@given('the platform admin creates tenant "a" and tenant "b" with one user each')
def create_two_tenants(context):
    for key in ("a", "b"):
        tenant = _api(context, "POST", "/api/v1/admin/tenants", {"name": f"{context.uid}-{key}"})
        user = _api(context, "POST", f"/api/v1/admin/tenants/{tenant['id']}/users",
                    {"email": f"{context.uid}-{key}@example.test", "role": "owner"})
        context.vars[f"tenant_{key}"] = tenant["id"]
        context.vars[f"token_{key}"] = user["token"]   # test profile returns a ready-to-use bearer token


# ------------------------------------------------------------------ inventory and reservations

@given('a property with a room type "{code}" that has {rooms:d} room available from "{start}" for {nights:d} nights')
@given('a property with a room type "{code}" that has {rooms:d} rooms available from "{start}" for {nights:d} nights')
def property_with_room_type(context, code, rooms, start, nights):
    _create_property_with_room_type(context, code, rooms, start, nights)


@given('the property changes its cancellation policy to "{code}"')
@when('the property changes its cancellation policy to "{code}"')
def change_policy(context, code):
    _api(context, "PUT", f"/api/v1/properties/{context.vars['property']}/cancellation-policy", {"code": code})


# ------------------------------------------------------------------ folio and invoicing

def _stay_with_folio(context, check_out):
    _create_property_with_room_type(context, f"{context.uid}-STD", 1, "{{day}}", 3)
    reservation = _api(context, "POST", "/api/v1/reservations", {
        "propertyId": context.vars["property"], "roomTypeId": context.vars["room_type"],
        "arrival": _expand(context, "{{day}}"), "departure": _expand(context, "{{day+1}}"), "adults": 1,
        "guest": {"firstName": "Setup", "lastName": context.uid}})
    context.vars["reservation"] = reservation["id"]
    stay = _api(context, "POST", f"/api/v1/reservations/{reservation['id']}/check-in")
    context.vars["folio"] = stay["folioId"]
    if check_out:
        _api(context, "POST", f"/api/v1/folios/{stay['folioId']}/postings", {
            "transactionCode": "ROOM", "description": "Night 1", "amount": {"amount": "1000.0000", "currency": "MXN"}})
        _api(context, "POST", f"/api/v1/folios/{stay['folioId']}/payments", {
            "method": "CASH", "amount": {"amount": "1160.0000", "currency": "MXN"}})
        _api(context, "POST", f"/api/v1/reservations/{reservation['id']}/check-out")


@given('a checked-in guest with an open folio "{name}"')
def checked_in_guest(context, name):
    _stay_with_folio(context, check_out=False)


@given('a checked-out guest with a settled folio "{name}" and a valid fiscal profile')
def checked_out_guest(context, name):
    _stay_with_folio(context, check_out=True)
    profile = _api(context, "POST", "/api/v1/fiscal-profiles", {
        "rfc": "XAXX010101000", "legalName": "PUBLICO EN GENERAL", "taxRegimeCode": "616",
        "fiscalPostalCode": "06600", "cfdiUseCode": "S01"})
    context.vars["fiscal_profile"] = profile["id"]


# ------------------------------------------------------------------ taxes

@given('a property in state "{state}" with IVA zone "{zone}" and an ISH rule of {percent} percent valid from "{start}"')
def property_with_tax_rules(context, state, zone, percent, start):
    _create_property_with_room_type(context, f"{context.uid}-STD", 1, start, 3)
    prop = context.vars["property"]
    _api(context, "PUT", f"/api/v1/properties/{prop}/tax-zone", {"zone": zone, "validFrom": _expand(context, start)})
    _api(context, "POST", "/api/v1/admin/tax-rules", {
        "taxCode": "ISH", "stateCode": state,
        "rate": str(float(percent) / 100), "appliesTo": "room", "validFrom": _expand(context, start)})


@given('the property changes to IVA zone "{zone}" from "{start}"')
def change_iva_zone(context, zone, start):
    _api(context, "PUT", f"/api/v1/properties/{context.vars['property']}/tax-zone",
         {"zone": zone, "validFrom": _expand(context, start)})


@given('the property has a room night price of "{amount}" on "{day}"')
def room_night_price(context, amount, day):
    _api(context, "PUT", f"/api/v1/properties/{context.vars['property']}/rates/BAR/prices", {
        "roomTypeId": context.vars["room_type"], "date": _expand(context, day),
        "amount": {"amount": amount, "currency": "MXN"}})


@when('a reservation stays the night of "{day}" and the room charge is posted')
def stay_and_post(context, day):
    arrival = _expand(context, day)
    departure = (date.fromisoformat(arrival) + timedelta(days=1)).isoformat()
    reservation = _api(context, "POST", "/api/v1/reservations", {
        "propertyId": context.vars["property"], "roomTypeId": context.vars["room_type"],
        "arrival": arrival, "departure": departure,
        "adults": 1, "guest": {"firstName": "Tax", "lastName": context.uid}})
    stay = _api(context, "POST", f"/api/v1/reservations/{reservation['id']}/check-in")
    posting = _api(context, "POST", f"/api/v1/folios/{stay['folioId']}/postings/room-night",
                   {"date": _expand(context, day)})
    context.vars["posting"] = posting["id"]
    context.json = posting


@then('the posting for the night has a tax line "{tax}" with amount "{amount}"')
def has_tax_line(context, tax, amount):
    lines = _matches(context, f"$.taxLines[?(@.code=='{tax}')].amount")
    assert lines, f"no {tax} tax line in {context.json}"
    assert lines[0] == amount, f"{tax}: expected {amount}, got {lines[0]}"


@then('the posting for the night has no tax line "{tax}"')
def has_no_tax_line(context, tax):
    assert not _matches(context, f"$.taxLines[?(@.code=='{tax}')]"), f"unexpected {tax} tax line in {context.json}"
