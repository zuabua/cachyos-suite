from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock


PROJECT_ROOT = Path(__file__).resolve().parents[1]
BIN = PROJECT_ROOT / "bin"
sys.path.insert(0, str(BIN))

from cozy_notify import (  # noqa: E402
    NotificationError,
    NotificationRequest,
    deliver,
    notification_command,
)


class NotificationDeliveryTests(unittest.TestCase):
    def test_command_preserves_message_and_explicit_policy(self) -> None:
        request = NotificationRequest(
            summary="Screenshot saved",
            body="/private/example.png",
            app_name="Cozy Capture",
            urgency="low",
            icon="camera-photo-symbolic",
            expire_ms=2200,
            private=True,
        )
        command = notification_command(request, "/usr/bin/notify-send")
        self.assertIn("--app-name=Cozy Capture", command)
        self.assertIn("--urgency=low", command)
        self.assertIn("--expire-time=2200", command)
        self.assertIn("--hint=boolean:x-cozy-private:true", command)
        self.assertNotIn("--hint=boolean:transient:true", command)
        self.assertEqual(command[-2:], ["Screenshot saved", "/private/example.png"])

    def test_request_rejects_unknown_fields_and_invalid_limits(self) -> None:
        with self.assertRaises(ValueError):
            NotificationRequest.from_mapping({"summary": "Safe", "metadata": "no"})
        with self.assertRaises(ValueError):
            NotificationRequest(summary="x" * 501).validated()
        with self.assertRaises(ValueError):
            NotificationRequest(summary="Safe", expire_ms=-1).validated()

    @mock.patch("cozy_notify.record_event")
    def test_success_records_only_a_fixed_diagnostic_event(self, event: mock.Mock) -> None:
        observed: list[str] = []

        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            observed.extend(command)
            return subprocess.CompletedProcess(command, 0)

        result = deliver(
            NotificationRequest(summary="Personal title", body="Personal body"),
            runner=runner,
            executable="/bin/true",
        )
        self.assertTrue(result.delivered)
        self.assertIn("Personal body", observed)
        event.assert_called_once_with(
            "notification_delivery", "delivered", outcome="success", code=0
        )
        self.assertNotIn("Personal", repr(event.call_args))

    @mock.patch("cozy_notify.record_event")
    def test_backend_failure_has_a_content_free_reason(self, event: mock.Mock) -> None:
        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            return subprocess.CompletedProcess(command, 5, stderr="Personal body")

        with self.assertRaises(NotificationError) as caught:
            deliver(
                NotificationRequest(summary="Personal title", body="Personal body"),
                runner=runner,
                executable="/bin/false",
            )
        self.assertEqual(caught.exception.reason, "was rejected")
        self.assertNotIn("Personal", str(caught.exception))
        event.assert_called_once_with(
            "notification_delivery", "delivery_failed",
            severity="warning", outcome="failure", code=5,
        )

    @mock.patch("cozy_notify.record_event")
    def test_timeout_is_bounded_and_content_free(self, event: mock.Mock) -> None:
        def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
            raise subprocess.TimeoutExpired(command, 5, output="Personal body")

        with self.assertRaises(NotificationError) as caught:
            deliver(
                NotificationRequest(summary="Personal title", body="Personal body"),
                runner=runner,
                executable="/bin/true",
            )
        self.assertEqual(caught.exception.code, 124)
        self.assertNotIn("Personal", str(caught.exception))
        event.assert_called_once()

    def test_cli_reads_content_from_stdin_and_never_echoes_it_on_failure(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            environment = {
                **os.environ,
                "XDG_STATE_HOME": str(root / "state"),
                "COZY_NOTIFY_COMMAND": "/bin/false",
            }
            secret = "private-notification-content"
            result = subprocess.run(
                [str(BIN / "cozy-notify"), "send"],
                input=json.dumps({"summary": "Test", "body": secret, "private": True}),
                env=environment,
                text=True,
                capture_output=True,
                check=False,
                timeout=10,
            )
            self.assertEqual(result.returncode, 1)
            self.assertEqual(
                json.loads(result.stdout),
                {"delivered": False, "reason": "was rejected", "code": 1},
            )
            self.assertNotIn(secret, result.stdout + result.stderr)
            events = (root / "state" / "cozy-desktop" / "events.json").read_text(
                encoding="utf-8"
            )
            self.assertNotIn(secret, events)


if __name__ == "__main__":
    unittest.main()
