"""Step vocabulary of the conformance suite. Deliberately small so it can be ported to another Gherkin runner.

Every step talks to the system only through HTTP (BASE_URL). See conformance/README.md for the table of steps.
"""
import json
import re
import time
from concurrent.futures import ThreadPoolExecutor

import requests
from behave import given, when, then, step
from jsonpath_ng.ext import parse as jsonpath_parse

TIMEOUT = 30


# ---------------------------------------------------------------- helpers

def _expand(context, text):
    """Replace {{run}}, {{uid}}, {{day}}, {{day+N}}, {{day-N}} and remembered values."""
    def repl(match):
        key = match.group(1).strip()
        if key == "run":
            return context.run_id
        if key == "uid":
            return context.uid
        m = re.fullmatch(r"day(?:([+-])(\d+))?", key)
        if m:
            offset = int(m.group(2) or 0) * (-1 if m.group(1) == "-" else 1)
            return context.day_plus(offset)
        if key in context.vars:
            return str(context.vars[key])
        raise KeyError(f"nothing remembered as {{{{{key}}}}}")
    return re.sub(r"\{\{([^}]+)\}\}", repl, text)


def _send(context, method, path, body=None):
    url = context.base_url + _expand(context, path)
    headers = dict(context.headers)
    kwargs = {"headers": headers, "timeout": TIMEOUT}
    if body is not None:
        kwargs["data"] = _expand(context, body).encode("utf-8")
        headers.setdefault("Content-Type", "application/json")
    response = requests.request(method, url, **kwargs)
    context.response = response
    try:
        context.json = response.json() if response.content else None
    except ValueError:
        context.json = None
    return response


def _matches(context, expression):
    if context.json is None:
        return []
    return [m.value for m in jsonpath_parse(_expand(context, expression)).find(context.json)]


def _literal(context, text):
    """A JSON literal (3, true, "text", null) after expanding {{...}}."""
    return json.loads(_expand(context, text))


# ---------------------------------------------------------------- requests

@step('I send {method} to "{path}"')
def send_plain(context, method, path):
    _send(context, method, path)


@step('I send {method} to "{path}" with JSON')
def send_json(context, method, path):
    _send(context, method, path, context.text)


@step('I set the header "{name}" to "{value}"')
def set_header(context, name, value):
    context.headers[name] = _expand(context, value)


@step('I clear the header "{name}"')
def clear_header(context, name):
    context.headers.pop(name, None)


@step('I use the bearer token "{token}"')
def use_token(context, token):
    context.headers["Authorization"] = "Bearer " + _expand(context, token)


# ---------------------------------------------------------------- assertions

@then('the response status is {status:d}')
def status_is(context, status):
    assert context.response.status_code == status, (
        f"expected {status}, got {context.response.status_code}: {context.response.text[:500]}")


@then('the response header "{name}" is present')
def header_present(context, name):
    assert name in context.response.headers, f"header {name} missing: {dict(context.response.headers)}"


@then('the JSON at "{expression}" equals {literal}')
def json_equals(context, expression, literal):
    values = _matches(context, expression)
    assert values, f"no match for {expression} in {context.json}"
    expected = _literal(context, literal)
    assert values[0] == expected, f"{expression}: expected {expected!r}, got {values[0]!r}"


@then('the JSON at "{expression}" is null')
def json_is_null(context, expression):
    values = _matches(context, expression)
    assert values and values[0] is None, f"{expression}: expected null, got {values}"


@then('the JSON at "{expression}" exists')
def json_exists(context, expression):
    assert _matches(context, expression), f"{expression} does not exist in {context.json}"


@then('the JSON at "{expression}" does not exist')
def json_missing(context, expression):
    assert not _matches(context, expression), f"{expression} exists: {_matches(context, expression)}"


@then('the JSON at "{expression}" has {count:d} items')
def json_count(context, expression, count):
    values = _matches(context, expression)
    # a filter expression returns the matching items; a path to a list returns the list itself
    items = values[0] if len(values) == 1 and isinstance(values[0], list) else values
    assert len(items) == count, f"{expression}: expected {count} items, got {len(items)}"


@then('the JSON at "{expression}" is at least {minimum:d}')
def json_at_least(context, expression, minimum):
    values = _matches(context, expression)
    assert values and values[0] >= minimum, f"{expression}: expected >= {minimum}, got {values}"


@then('the JSON at "{expression}" contains {literal}')
def json_contains(context, expression, literal):
    values = _matches(context, expression)
    expected = _literal(context, literal)
    haystack = values[0] if len(values) == 1 and isinstance(values[0], (list, str)) else values
    assert expected in haystack, f"{expression}: {expected!r} not in {haystack!r}"


@step('I remember the JSON at "{expression}" as "{name}"')
def remember(context, expression, name):
    values = _matches(context, expression)
    assert values, f"no match for {expression} in {context.json}"
    context.vars[name] = values[0]


# ---------------------------------------------------------------- asynchronous behaviour

@step('within {seconds:d} seconds GET "{path}" has the JSON at "{expression}" equal to {literal}')
def eventually_equals(context, seconds, path, expression, literal):
    """Polls for work done through the outbox (CFDI stamping, channel sync, notifications)."""
    expected = _literal(context, literal)
    deadline = time.time() + seconds
    last = None
    while True:
        _send(context, "GET", path)
        values = _matches(context, expression)
        last = values[0] if values else None
        if values and last == expected:
            return
        if time.time() >= deadline:
            raise AssertionError(f"after {seconds}s {path} {expression} is {last!r}, expected {expected!r}")
        time.sleep(0.5)


# ---------------------------------------------------------------- concurrency

@when('I send {count:d} parallel {method} requests to "{path}" with JSON')
def send_parallel(context, count, method, path):
    """Fires the same request at once. Used for races such as overbooking."""
    body = _expand(context, context.text)
    url = context.base_url + _expand(context, path)
    headers = dict(context.headers)
    headers.setdefault("Content-Type", "application/json")

    def call(_):
        return requests.request(method, url, data=body.encode("utf-8"), headers=headers, timeout=TIMEOUT)

    with ThreadPoolExecutor(max_workers=count) as pool:
        context.responses = list(pool.map(call, range(count)))


@then('exactly {count:d} of the parallel responses have status {status:d}')
def parallel_status_count(context, count, status):
    got = [r.status_code for r in context.responses]
    actual = got.count(status)
    assert actual == count, f"expected {count} responses with {status}, got {actual}: {got}"


@step('I remember the JSON at "{expression}" of the parallel response with status {status:d} as "{name}"')
def remember_from_parallel(context, expression, status, name):
    for response in context.responses:
        if response.status_code == status:
            matches = jsonpath_parse(_expand(context, expression)).find(response.json())
            assert matches, f"no match for {expression} in {response.text[:300]}"
            context.vars[name] = matches[0].value
            return
    raise AssertionError(f"no parallel response with status {status}")


# ---------------------------------------------------------------- test clock (test profile only)

@given('the test clock is set to "{instant}"')
def set_clock(context, instant):
    """Needs the server to run with the test profile exposing POST /test/clock. Skipped otherwise."""
    response = requests.post(context.base_url + "/test/clock", json={"now": _expand(context, instant)},
                             headers=dict(context.headers), timeout=TIMEOUT)
    assert response.status_code in (200, 204), (
        f"test clock endpoint not available ({response.status_code}); run the server with the test profile")
