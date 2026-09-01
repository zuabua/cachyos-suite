"""Consistent desktop-notification delivery without diagnostic content leakage."""

from __future__ import annotations

import os
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Mapping

from cozy_log import record_event


URGENCIES = frozenset({"low", "normal", "critical"})
MAX_SUMMARY = 500
MAX_BODY = 4000
MAX_APP_NAME = 160
MAX_ICON = 1000


class NotificationError(RuntimeError):
    """A fixed-reason delivery error that never contains notification text."""

    def __init__(self, reason: str, code: int) -> None:
        self.reason = reason
        self.code = code
        super().__init__(f"Notification delivery {reason} (code {code})")


def _text(value: object, field: str, maximum: int, *, required: bool = False) -> str:
    if not isinstance(value, str):
        raise ValueError(f"{field} must be text")
    if "\0" in value:
        raise ValueError(f"{field} contains an unsupported character")
    if required and not value.strip():
        raise ValueError(f"{field} cannot be empty")
    if len(value) > maximum:
        raise ValueError(f"{field} is too long")
    return value


@dataclass(frozen=True)
class NotificationRequest:
    summary: str
    body: str = ""
    app_name: str = "Cozy"
    urgency: str = "normal"
    icon: str = ""
    expire_ms: int | None = None
    transient: bool = False
    private: bool = False

    def validated(self) -> "NotificationRequest":
        summary = _text(self.summary, "summary", MAX_SUMMARY, required=True)
        body = _text(self.body, "body", MAX_BODY)
        app_name = _text(self.app_name, "app_name", MAX_APP_NAME, required=True)
        icon = _text(self.icon, "icon", MAX_ICON)
        if self.urgency not in URGENCIES:
            raise ValueError("urgency must be low, normal, or critical")
        if self.expire_ms is not None and (
            not isinstance(self.expire_ms, int)
            or isinstance(self.expire_ms, bool)
            or not 0 <= self.expire_ms <= 600000
        ):
            raise ValueError("expire_ms must be between 0 and 600000")
        if not isinstance(self.transient, bool) or not isinstance(self.private, bool):
            raise ValueError("transient and private must be booleans")
        return NotificationRequest(
            summary=summary,
            body=body,
            app_name=app_name,
            urgency=self.urgency,
            icon=icon,
            expire_ms=self.expire_ms,
            transient=self.transient,
            private=self.private,
        )

    @classmethod
    def from_mapping(cls, value: Mapping[str, object]) -> "NotificationRequest":
        allowed = {
            "summary", "body", "app_name", "urgency", "icon", "expire_ms",
            "transient", "private",
        }
        unknown = set(value) - allowed
        if unknown:
            raise ValueError("Notification request has unknown fields")
        if "summary" not in value:
            raise ValueError("Notification request requires summary")
        return cls(
            summary=value["summary"],  # type: ignore[arg-type]
            body=value.get("body", ""),  # type: ignore[arg-type]
            app_name=value.get("app_name", "Cozy"),  # type: ignore[arg-type]
            urgency=value.get("urgency", "normal"),  # type: ignore[arg-type]
            icon=value.get("icon", ""),  # type: ignore[arg-type]
            expire_ms=value.get("expire_ms"),  # type: ignore[arg-type]
            transient=value.get("transient", False),  # type: ignore[arg-type]
            private=value.get("private", False),  # type: ignore[arg-type]
        ).validated()


@dataclass(frozen=True)
class DeliveryResult:
    delivered: bool
    reason: str
    code: int

    def as_dict(self) -> dict[str, object]:
        return {"delivered": self.delivered, "reason": self.reason, "code": self.code}


Runner = Callable[..., subprocess.CompletedProcess[str]]


def notification_command(request: NotificationRequest, executable: str) -> list[str]:
    value = request.validated()
    command = [
        executable,
        f"--app-name={value.app_name}",
        f"--urgency={value.urgency}",
    ]
    if value.expire_ms is not None:
        command.append(f"--expire-time={value.expire_ms}")
    if value.icon:
        command.append(f"--icon={value.icon}")
    if value.transient:
        command.append("--hint=boolean:transient:true")
    if value.private:
        command.append("--hint=boolean:x-cozy-private:true")
    command.extend([value.summary, value.body])
    return command


def _resolve_executable(configured: str | None = None) -> str | None:
    candidate = configured or os.environ.get("COZY_NOTIFY_COMMAND", "notify-send")
    if "/" in candidate:
        path = Path(candidate)
        return str(path) if path.is_file() and os.access(path, os.X_OK) else None
    return shutil.which(candidate)


def deliver(
    request: NotificationRequest,
    *,
    runner: Runner = subprocess.run,
    executable: str | None = None,
) -> DeliveryResult:
    value = request.validated()
    resolved = _resolve_executable(executable)
    if resolved is None:
        record_event(
            "notification_delivery", "delivery_failed",
            severity="warning", outcome="failure", code=127,
        )
        raise NotificationError("unavailable", 127)
    try:
        completed = runner(
            notification_command(value, resolved),
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
            check=False,
        )
    except subprocess.TimeoutExpired as error:
        record_event(
            "notification_delivery", "delivery_failed",
            severity="warning", outcome="failure", code=124,
        )
        raise NotificationError("timed out", 124) from error
    except OSError as error:
        record_event(
            "notification_delivery", "delivery_failed",
            severity="warning", outcome="failure", code=126,
        )
        raise NotificationError("could not start", 126) from error
    if completed.returncode != 0:
        code = max(-32768, min(32767, int(completed.returncode)))
        record_event(
            "notification_delivery", "delivery_failed",
            severity="warning", outcome="failure", code=code,
        )
        raise NotificationError("was rejected", code)
    record_event("notification_delivery", "delivered", outcome="success", code=0)
    return DeliveryResult(True, "delivered", 0)


def deliver_best_effort(request: NotificationRequest) -> DeliveryResult:
    try:
        return deliver(request)
    except (NotificationError, ValueError) as error:
        if isinstance(error, NotificationError):
            return DeliveryResult(False, error.reason, error.code)
        return DeliveryResult(False, "invalid request", 2)


def delivery_status() -> dict[str, object]:
    executable = _resolve_executable()
    return {
        "available": executable is not None,
        "backend": "notify-send" if executable is not None else None,
        "timeout_seconds": 5,
        "stdin_requests": True,
    }
