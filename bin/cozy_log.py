"""Bounded, privacy-safe structured events for Cozy diagnostics."""

from __future__ import annotations

import datetime as dt
import os
import re
import time
from collections import Counter
from pathlib import Path
from typing import Callable

from cozy_state import JsonStore, StateError


HOME = Path.home()
STATE_ROOT = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state"))
EVENTS_PATH = STATE_ROOT / "cozy-desktop" / "events.json"
SEVERITIES = frozenset({"debug", "info", "warning", "error"})
OUTCOMES = frozenset({
    "success", "failure", "engaged", "restored", "enabled", "disabled",
    "suppressed", "low", "critical", "normal",
})
IDENTIFIER = re.compile(r"^[a-z][a-z0-9_.-]{0,47}$")
ALLOWED_EVENTS = frozenset({
    ("bar", "layout_saved"),
    ("bar", "layout_reset"),
    ("bar", "operation_failed"),
    ("battery", "warning_raised"),
    ("battery", "warning_cleared"),
    ("battery", "warning_reset"),
    ("battery", "operation_failed"),
    ("game_auto", "automatic_engaged"),
    ("game_auto", "automatic_restored"),
    ("game_auto", "manual_override"),
    ("game_auto", "setting_changed"),
    ("game_auto", "operation_failed"),
    ("notification_delivery", "delivered"),
    ("notification_delivery", "delivery_failed"),
    ("desktop_ipc", "hypr_action_completed"),
    ("desktop_ipc", "hypr_action_failed"),
    ("desktop_ipc", "shell_call_failed"),
})


def _default_state() -> dict[str, object]:
    return {"version": 1, "events": []}


def _valid_identifier(value: object) -> bool:
    return isinstance(value, str) and IDENTIFIER.fullmatch(value) is not None


def _normalize_event(value: object) -> dict[str, object] | None:
    if not isinstance(value, dict):
        return None
    timestamp = value.get("at")
    severity = value.get("severity")
    component = value.get("component")
    event = value.get("event")
    if (
        not isinstance(timestamp, int) or isinstance(timestamp, bool) or timestamp < 0
        or severity not in SEVERITIES
        or not _valid_identifier(component)
        or not _valid_identifier(event)
        or (component, event) not in ALLOWED_EVENTS
    ):
        return None
    normalized: dict[str, object] = {
        "at": timestamp,
        "severity": severity,
        "component": component,
        "event": event,
    }
    outcome = value.get("outcome")
    if outcome in OUTCOMES:
        normalized["outcome"] = outcome
    code = value.get("code")
    if isinstance(code, int) and not isinstance(code, bool) and -32768 <= code <= 32767:
        normalized["code"] = code
    return normalized


def _normalize_state(value: object) -> dict[str, object]:
    events = value.get("events", []) if isinstance(value, dict) else []
    normalized = []
    for event in events if isinstance(events, list) else []:
        safe = _normalize_event(event)
        if safe is not None:
            normalized.append(safe)
    return {"version": 1, "events": normalized}


def _bounded_state(value: object, max_events: int) -> dict[str, object]:
    normalized = _normalize_state(value)
    normalized["events"] = normalized["events"][-max_events:]
    return normalized


class EventLog:
    """A fixed-schema event log with count and age retention."""

    def __init__(
        self,
        path: Path = EVENTS_PATH,
        *,
        max_events: int = 256,
        retention_days: int = 14,
        clock: Callable[[], float] = time.time,
    ) -> None:
        if max_events < 1 or retention_days < 1:
            raise ValueError("Event retention must be positive")
        self.max_events = max_events
        self.retention_seconds = retention_days * 86400
        self.clock = clock
        self.store = JsonStore(
            path,
            _default_state,
            expected_type=dict,
            strict=False,
            normalizer=lambda value: _bounded_state(value, self.max_events),
        )

    def record(
        self,
        component: str,
        event: str,
        *,
        severity: str = "info",
        outcome: str | None = None,
        code: int | None = None,
    ) -> dict[str, object]:
        if not _valid_identifier(component) or not _valid_identifier(event):
            raise ValueError("Component and event must be fixed lowercase identifiers")
        if (component, event) not in ALLOWED_EVENTS:
            raise ValueError("Event is not in the diagnostic allowlist")
        if severity not in SEVERITIES:
            raise ValueError("Unknown event severity")
        if outcome is not None and outcome not in OUTCOMES:
            raise ValueError("Unknown event outcome")
        if code is not None and (
            not isinstance(code, int) or isinstance(code, bool) or not -32768 <= code <= 32767
        ):
            raise ValueError("Event code is outside the supported range")

        now = int(self.clock())
        record: dict[str, object] = {
            "at": now,
            "severity": severity,
            "component": component,
            "event": event,
        }
        if outcome is not None:
            record["outcome"] = outcome
        if code is not None:
            record["code"] = code

        def append(value: dict[str, object]) -> None:
            cutoff = now - self.retention_seconds
            events = [item for item in value["events"] if int(item["at"]) >= cutoff]
            events.append(record)
            value["events"] = events[-self.max_events:]

        self.store.update(append)
        return dict(record)

    def events(self, limit: int | None = None) -> list[dict[str, object]]:
        cutoff = int(self.clock()) - self.retention_seconds
        values = [
            value for value in self.store.read()["events"]
            if int(value["at"]) >= cutoff
        ]
        if limit is not None:
            values = [] if limit <= 0 else values[-limit:]
        return [dict(value) for value in values]

    def summary(self) -> dict[str, object]:
        events = self.events()
        severities = Counter(str(value["severity"]) for value in events)
        components = Counter(str(value["component"]) for value in events)
        latest = events[-1] if events else None
        latest_at = None
        if latest is not None:
            latest_at = dt.datetime.fromtimestamp(
                int(latest["at"]), tz=dt.timezone.utc
            ).isoformat().replace("+00:00", "Z")
        return {
            "version": 1,
            "total": len(events),
            "by_severity": dict(sorted(severities.items())),
            "by_component": dict(sorted(components.items())),
            "latest_at": latest_at,
            "latest_event": (
                f"{latest['component']}.{latest['event']}" if latest is not None else None
            ),
        }

    def clear(self) -> None:
        self.store.write(_default_state())


def record_event(
    component: str,
    event: str,
    *,
    severity: str = "info",
    outcome: str | None = None,
    code: int | None = None,
) -> bool:
    """Record an event without ever failing the feature being observed."""
    try:
        EventLog().record(
            component, event, severity=severity, outcome=outcome, code=code
        )
        return True
    except (OSError, StateError, ValueError):
        return False
