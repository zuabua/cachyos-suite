"""Typed, timeout-bounded Hyprland and Quickshell communication for Cozy."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

from cozy_log import record_event


HYPR_RESOURCES = frozenset({"activewindow", "binds", "clients", "devices", "monitors"})
SHELL_CALLS: dict[tuple[str, str], tuple[str, ...] | None] = {
    ("launcher", "toggle"): (),
    ("clipboard", "toggle"): (),
    ("wallpaper", "toggle"): (),
    ("keybinds", "toggle"): (),
    ("inbox", "toggle"): (),
    ("overview", "toggle"): (),
    ("clock", "toggle"): (),
    ("audio", "toggle"): (),
    ("settings", "toggle"): (),
    ("settings", "open"): (
        "overview", "appearance", "audio", "connectivity", "input", "keyboard",
        "displays", "applications", "power", "notifications", "gaming", "backup",
        "system",
    ),
    ("quicksettings", "open"): ("wifi", "bluetooth", "brightness", "storage"),
    ("quicksettings", "close"): (),
    ("island", "captured"): ("copied", "saved"),
    ("ambient", "open"): (),
    ("ambient", "close"): (),
    ("morning", "check"): (),
    ("morning", "preview"): (),
    ("osd", "volume"): (),
    ("osd", "microphone"): (),
    ("osd", "brightness"): (),
    ("media", "toggle"): (),
    ("media", "playPause"): (),
    ("media", "previous"): (),
    ("media", "next"): (),
    ("notifications", "open"): (),
    ("notifications", "close"): (),
    ("notifications", "toggle"): (),
}
MAX_OUTPUT_BYTES = 2 * 1024 * 1024


class IpcError(RuntimeError):
    """A categorical IPC failure that never includes response or argument content."""

    def __init__(self, backend: str, reason: str, code: int) -> None:
        self.backend = backend
        self.reason = reason
        self.code = code
        super().__init__(f"{backend} communication {reason} (code {code})")


@dataclass(frozen=True)
class CommandResult:
    stdout: str
    code: int


Runner = Callable[..., subprocess.CompletedProcess[str]]


def _resolve(name: str, configured: str | None = None) -> str | None:
    candidate = configured or os.environ.get(
        "COZY_HYPRCTL_COMMAND" if name == "hyprctl" else "COZY_QS_COMMAND", name
    )
    if "/" in candidate:
        path = Path(candidate)
        return str(path) if path.is_file() and os.access(path, os.X_OK) else None
    return shutil.which(candidate)


def _execute(
    backend: str,
    command: list[str],
    *,
    runner: Runner = subprocess.run,
    timeout: int = 4,
) -> CommandResult:
    try:
        result = runner(
            command,
            text=True,
            capture_output=True,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as error:
        raise IpcError(backend, "timed out", 124) from error
    except OSError as error:
        raise IpcError(backend, "could not start", 126) from error
    if result.returncode != 0:
        code = max(-32768, min(32767, int(result.returncode)))
        raise IpcError(backend, "was rejected", code)
    if len(result.stdout.encode("utf-8")) > MAX_OUTPUT_BYTES:
        raise IpcError(backend, "response was too large", 75)
    return CommandResult(result.stdout, 0)


def hypr_json(
    resource: str,
    *,
    expected_type: type | tuple[type, ...] | None = None,
    runner: Runner = subprocess.run,
    executable: str | None = None,
) -> object:
    if resource not in HYPR_RESOURCES:
        raise ValueError("Hyprland resource is not allowlisted")
    resolved = _resolve("hyprctl", executable)
    if resolved is None:
        raise IpcError("Hyprland", "is unavailable", 127)
    result = _execute("Hyprland", [resolved, "-j", resource], runner=runner)
    try:
        value = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        raise IpcError("Hyprland", "returned invalid JSON", 65) from error
    if expected_type is not None and not isinstance(value, expected_type):
        raise IpcError("Hyprland", "returned an unexpected JSON type", 65)
    return value


def hypr_reload(
    *,
    config_only: bool = False,
    runner: Runner = subprocess.run,
    executable: str | None = None,
) -> None:
    resolved = _resolve("hyprctl", executable)
    if resolved is None:
        raise IpcError("Hyprland", "is unavailable", 127)
    command = [resolved, "reload"]
    if config_only:
        command.append("config-only")
    try:
        _execute("Hyprland", command, runner=runner)
    except IpcError as error:
        record_event(
            "desktop_ipc", "hypr_action_failed",
            severity="warning", outcome="failure", code=error.code,
        )
        raise
    record_event("desktop_ipc", "hypr_action_completed", outcome="success", code=0)


def hypr_dispatch(
    expression: str,
    *,
    runner: Runner = subprocess.run,
    executable: str | None = None,
) -> None:
    """Run one Lua dispatcher expression; callers must quote any text inside it."""
    if not expression.startswith("hl.dsp."):
        raise ValueError("Hyprland dispatch must be a dispatcher expression")
    resolved = _resolve("hyprctl", executable)
    if resolved is None:
        raise IpcError("Hyprland", "is unavailable", 127)
    try:
        _execute("Hyprland", [resolved, "dispatch", expression], runner=runner)
    except IpcError as error:
        record_event(
            "desktop_ipc", "hypr_action_failed",
            severity="warning", outcome="failure", code=error.code,
        )
        raise


def validate_shell_call(target: str, method: str, arguments: list[str]) -> None:
    policy = SHELL_CALLS.get((target, method))
    if policy is None:
        raise ValueError("Shell target and method are not allowlisted")
    if policy == ():
        if arguments:
            raise ValueError("Shell call does not accept arguments")
        return
    if len(arguments) != 1 or arguments[0] not in policy:
        raise ValueError("Shell call argument is not allowlisted")


def shell_call(
    target: str,
    method: str,
    arguments: list[str] | None = None,
    *,
    runner: Runner = subprocess.run,
    executable: str | None = None,
) -> None:
    values = list(arguments or [])
    validate_shell_call(target, method, values)
    resolved = _resolve("qs", executable)
    if resolved is None:
        raise IpcError("Quickshell", "is unavailable", 127)
    try:
        _execute(
            "Quickshell", [resolved, "ipc", "call", target, method, *values],
            runner=runner,
        )
    except IpcError as error:
        record_event(
            "desktop_ipc", "shell_call_failed",
            severity="warning", outcome="failure", code=error.code,
        )
        raise


def shell_call_best_effort(target: str, method: str, arguments: list[str] | None = None) -> bool:
    try:
        shell_call(target, method, arguments)
        return True
    except (IpcError, ValueError):
        return False


def communication_status(*, runner: Runner = subprocess.run) -> dict[str, object]:
    hypr_installed = _resolve("hyprctl") is not None
    shell_installed = _resolve("qs") is not None
    hypr_reachable = False
    shell_reachable = False
    if hypr_installed:
        try:
            hypr_json("monitors", expected_type=list, runner=runner)
            hypr_reachable = True
        except IpcError:
            pass
    if shell_installed:
        resolved = _resolve("qs")
        assert resolved is not None
        try:
            _execute("Quickshell", [resolved, "ipc", "show"], runner=runner)
            shell_reachable = True
        except IpcError:
            pass
    return {
        "hyprland": {"installed": hypr_installed, "reachable": hypr_reachable},
        "quickshell": {"installed": shell_installed, "reachable": shell_reachable},
        "timeout_seconds": 4,
    }
