"""behave hooks: base URL, per-run and per-scenario ids, date windows, and tag handling.

Environment variables:
  BASE_URL   system under test (default http://localhost:8080)
  RUN_WIP=1  also run scenarios tagged @wip (specified but not implemented yet)
  AUTH_ON=1  run scenarios tagged @auth (need a server with authentication on)
"""
import os
import random
import uuid
from datetime import date, timedelta


def before_all(context):
    context.base_url = os.environ.get("BASE_URL", "http://localhost:8080").rstrip("/")
    context.run_id = uuid.uuid4().hex[:8]
    context.run_wip = os.environ.get("RUN_WIP") == "1"
    context.auth_on = os.environ.get("AUTH_ON") == "1"


def before_scenario(context, scenario):
    tags = set(scenario.effective_tags)
    if "wip" in tags and not context.run_wip:
        scenario.skip("@wip: specified, not implemented yet (RUN_WIP=1 to run)")
        return
    if "auth" in tags and not context.auth_on:
        scenario.skip("@auth: needs a server with authentication on (AUTH_ON=1)")
        return

    context.uid = f"{context.run_id}-{uuid.uuid4().hex[:6]}"   # unique per scenario
    context.vars = {}
    context.headers = {"Accept": "application/json"}
    context.response = None
    context.responses = []
    context.json = None

    # Each scenario gets its own date window far in the future, so shared databases never collide.
    start = date(2100, 1, 1) + timedelta(days=random.randint(0, 36000))
    context.day_plus = lambda n, start=start: (start + timedelta(days=n)).isoformat()
