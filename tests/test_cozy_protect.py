from __future__ import annotations

import json
import fcntl
import os
import stat
import subprocess
import tempfile
import time
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
HELPER = PROJECT_ROOT / "bin" / "cozy-protect"


class CozyProtectTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.home = self.root / "home"
        self.home.mkdir()
        self.config = self.root / "config"
        self.state = self.root / "state"
        self.runtime = self.root / "runtime"
        self.runtime.mkdir(mode=0o700)
        self.secret_root = self.root / "secrets"
        self.secret_root.mkdir()
        self.calls = self.root / "restic-calls.jsonl"
        self.repository_marker = self.root / "repository-created"
        self.cleared_marker = self.root / "repository-cleared"
        self.restic = self.root / "restic"
        self.secret_tool = self.root / "secret-tool"
        self.restic.write_text(
            """#!/usr/bin/env python3
import json, os, pathlib, sys, time
args = sys.argv[1:]
with open(os.environ["COZY_PROTECT_CALLS"], "a", encoding="utf-8") as handle:
    handle.write(json.dumps({"args": args, "cwd": os.getcwd(),
        "has_b2": bool(os.environ.get("AWS_SECRET_ACCESS_KEY")),
        "has_password": bool(os.environ.get("RESTIC_PASSWORD"))}) + "\\n")
if args and args[0] == "init":
    pathlib.Path(os.environ["COZY_PROTECT_REPOSITORY_MARKER"]).touch()
    print(json.dumps({"id": "repository"}))
elif args and args[0] == "snapshots":
    if not pathlib.Path(os.environ["COZY_PROTECT_REPOSITORY_MARKER"]).exists():
        print("repository does not exist", file=sys.stderr)
        sys.exit(10)
    if pathlib.Path(os.environ["COZY_PROTECT_CLEARED_MARKER"]).exists():
        print("[]")
    else:
        print(json.dumps([{"id": "a" * 64, "short_id": "a" * 8,
            "time": "2026-08-31T10:00:00Z", "hostname": "private-host",
            "paths": ["/home/private/Documents"], "tags": ["cozy-protect"]}]))
elif args and args[0] == "backup":
    pathlib.Path(os.environ["COZY_PROTECT_CLEARED_MARKER"]).unlink(missing_ok=True)
    print(json.dumps({"message_type": "status", "percent_done": 0.5,
        "files_done": 1, "total_files": 2, "bytes_done": 7,
        "total_bytes": 14, "seconds_remaining": 3,
        "current_files": ["Documents/private-name.txt"]}))
    print(json.dumps({"message_type": "summary", "snapshot_id": "b" * 64,
        "files_new": 1, "total_files_processed": 1, "total_bytes_processed": 7}))
elif args and args[0] == "ls":
    fake_size = int(os.environ.get("COZY_PROTECT_FAKE_FILE_SIZE", "7"))
    print(json.dumps({"struct_type": "snapshot", "hostname": "private-host"}))
    print(json.dumps({"struct_type": "node", "path": "/Documents", "type": "dir"}))
    print(json.dumps({"struct_type": "node", "path": "/Documents/Testfolder", "type": "dir"}))
    print(json.dumps({"struct_type": "node", "path": "/Documents/Testfolder/example.txt",
        "type": "file", "size": fake_size, "mtime": "2026-08-31T10:00:00Z"}))
elif args and args[0] == "restore":
    print(json.dumps({"message_type": "status", "percent_done": 0.4,
        "total_files": 5, "files_restored": 2, "files_skipped": 0,
        "total_bytes": 25, "bytes_restored": 10, "bytes_skipped": 0,
        "seconds_elapsed": 1}), flush=True)
    if os.environ.get("COZY_PROTECT_RESTORE_DELAY"):
        time.sleep(float(os.environ["COZY_PROTECT_RESTORE_DELAY"]))
    if os.environ.get("COZY_PROTECT_RESTORE_FAIL"):
        print(json.dumps({"message_type": "summary", "total_files": 5,
            "files_restored": 5, "files_skipped": 0, "total_bytes": 25,
            "bytes_restored": 25, "bytes_skipped": 0, "seconds_elapsed": 2}))
        sys.exit(1)
    target = pathlib.Path(args[args.index("--target") + 1])
    selected = [args[index + 1] for index, value in enumerate(args) if value == "--include"]
    if "/Documents/Testfolder" in selected:
        output = target / "Documents" / "Testfolder" / "example.txt"
        output.parent.mkdir(parents=True)
        output.write_text("restored", encoding="utf-8")
    elif not selected:
        first = target / "Documents" / "Testfolder" / "example.txt"
        second = target / "Pictures" / "photo.txt"
        first.parent.mkdir(parents=True)
        second.parent.mkdir(parents=True)
        first.write_text("restored", encoding="utf-8")
        second.write_text("photo", encoding="utf-8")
    print(json.dumps({"message_type": "summary", "total_files": 5,
        "files_restored": 5, "files_skipped": 0, "total_bytes": 25,
        "bytes_restored": 25, "bytes_skipped": 0, "seconds_elapsed": 2}))
elif args and args[0] == "check":
    pass
elif args and args[0] == "forget":
    if "--dry-run" in args:
        print(json.dumps([{
            "host": "private-host", "paths": ["/home/private/Documents"],
            "keep": [{"id": "a" * 64, "short_id": "a" * 8,
                "time": "2026-08-31T10:00:00Z", "hostname": "private-host",
                "paths": ["/home/private/Documents"], "tags": ["cozy-protect"]}],
            "remove": [{"id": "c" * 64, "short_id": "c" * 8,
                "time": "2026-08-30T10:00:00Z", "hostname": "private-host",
                "paths": ["/home/private/Documents"], "tags": ["cozy-protect"]}],
            "reasons": []
        }]))
    else:
        pathlib.Path(os.environ["COZY_PROTECT_CLEARED_MARKER"]).touch()
elif args and args[0] == "prune":
    pass
else:
    sys.exit(9)
""",
            encoding="utf-8",
        )
        self.restic.chmod(0o755)
        self.secret_tool.write_text(
            """#!/usr/bin/env python3
import os, pathlib, sys
root = pathlib.Path(os.environ["COZY_PROTECT_SECRET_ROOT"])
kind = sys.argv[-1]
path = root / kind
if sys.argv[1] == "store":
    path.write_text(sys.stdin.read().rstrip("\\n"), encoding="utf-8")
elif sys.argv[1] == "lookup" and path.exists():
    sys.stdout.write(path.read_text(encoding="utf-8"))
elif sys.argv[1] == "clear":
    path.unlink(missing_ok=True)
else:
    sys.exit(1)
""",
            encoding="utf-8",
        )
        self.secret_tool.chmod(0o755)
        self.environment = {
            **os.environ,
            "HOME": str(self.home),
            "XDG_CONFIG_HOME": str(self.config),
            "XDG_STATE_HOME": str(self.state),
            "XDG_RUNTIME_DIR": str(self.runtime),
            "COZY_PROTECT_RESTIC": str(self.restic),
            "COZY_PROTECT_SECRET_TOOL": str(self.secret_tool),
            "COZY_PROTECT_SECRET_ROOT": str(self.secret_root),
            "COZY_PROTECT_CALLS": str(self.calls),
            "COZY_PROTECT_REPOSITORY_MARKER": str(self.repository_marker),
            "COZY_PROTECT_CLEARED_MARKER": str(self.cleared_marker),
            "COZY_PROTECT_NOTIFY": "0",
        }

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def run_helper(
        self, *arguments: str, input_value: dict[str, str] | None = None,
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(HELPER), *arguments],
            input=None if input_value is None else json.dumps(input_value),
            env=self.environment,
            text=True,
            capture_output=True,
            check=False,
            timeout=15,
        )

    def setup_repository(self) -> Path:
        recovery = self.root / "recovery.json"
        result = self.run_helper(
            "setup", "--recovery-file", str(recovery),
            input_value={
                "endpoint": "https://s3.eu-central-003.backblazeb2.com",
                "bucket": "cozy-test-bucket",
                "repository_path": "cozy/restic",
                "key_id": "test-key-id",
                "application_key": "private-b2-application-key",
            },
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        return recovery

    def test_fresh_install_has_no_sources_and_creates_no_assumed_directories(self) -> None:
        result = self.run_helper("status")
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertFalse(value["configured"])
        self.assertEqual(value["sources"], [])
        self.assertEqual(value["sourceCount"], 0)
        self.assertFalse(value["ready"])
        self.assertFalse(value["retention"]["enabled"])
        self.assertEqual(value["retention"]["keepHourly"], 24)
        self.assertEqual(list(self.home.iterdir()), [])

    def test_setup_generates_recovery_password_and_keeps_secrets_out_of_state(self) -> None:
        recovery = self.setup_repository()
        self.assertEqual(stat.S_IMODE(recovery.stat().st_mode), 0o600)
        record = json.loads(recovery.read_text(encoding="utf-8"))
        self.assertGreaterEqual(len(record["repositoryPassword"]), 32)
        self.assertEqual(record["applicationKey"], "private-b2-application-key")
        config_path = self.config / "cozy" / "protect.json"
        config_text = config_path.read_text(encoding="utf-8")
        self.assertNotIn("private-b2-application-key", config_text)
        self.assertNotIn(record["repositoryPassword"], config_text)
        self.assertEqual(stat.S_IMODE(config_path.stat().st_mode), 0o600)
        calls = [json.loads(line) for line in self.calls.read_text().splitlines()]
        self.assertTrue(all(call["has_b2"] for call in calls))
        self.assertTrue(all(call["has_password"] for call in calls))

    def test_source_selection_is_explicit_home_relative_and_non_overlapping(self) -> None:
        self.setup_repository()
        selected = self.home / "Documents" / "Testfolder"
        selected.mkdir(parents=True)
        result = self.run_helper("source", "add", str(selected))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout)["sources"], ["Documents/Testfolder"])
        overlap = self.run_helper("source", "add", str(selected.parent))
        self.assertEqual(overlap.returncode, 2)
        self.assertIn("overlaps", overlap.stderr)
        missing = self.run_helper("source", "add", str(self.home / "Pictures"))
        self.assertEqual(missing.returncode, 2)
        self.assertFalse((self.home / "Pictures").exists())

    def test_backup_skips_missing_sources_but_refuses_when_all_are_missing(self) -> None:
        self.setup_repository()
        first = self.home / "Documents" / "First"
        second = self.home / "Documents" / "Second"
        first.mkdir(parents=True)
        second.mkdir()
        self.run_helper("source", "add", str(first))
        self.run_helper("source", "add", str(second))
        second.rmdir()
        result = self.run_helper("run")
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertEqual(value["unavailableSources"], ["Documents/Second"])
        self.assertEqual(value["summary"]["files_new"], 1)
        calls = [json.loads(line) for line in self.calls.read_text().splitlines()]
        backup = calls[-1]
        self.assertEqual(backup["cwd"], str(self.home))
        self.assertIn("Documents/First", backup["args"])
        self.assertNotIn("Documents/Second", backup["args"])
        first.rmdir()
        failed = self.run_helper("run")
        self.assertEqual(failed.returncode, 2)
        self.assertIn("Every configured", failed.stderr)

    def test_snapshot_outputs_exclude_host_and_original_absolute_paths(self) -> None:
        self.setup_repository()
        snapshots = self.run_helper("snapshots")
        self.assertEqual(snapshots.returncode, 0, snapshots.stderr)
        self.assertNotIn("private-host", snapshots.stdout)
        self.assertNotIn("/home/private", snapshots.stdout)
        snapshot_id = json.loads(snapshots.stdout)["snapshots"][0]["id"]
        files = self.run_helper("files", snapshot_id)
        self.assertEqual(files.returncode, 0, files.stderr)
        value = json.loads(files.stdout)
        self.assertEqual(
            value["items"][-1]["path"], "/Documents/Testfolder/example.txt"
        )

    def test_selective_restore_rebases_beneath_chosen_root_and_handles_conflicts(self) -> None:
        self.setup_repository()
        destination = self.root / "alternate"
        destination.mkdir()
        snapshot = "a" * 64
        result = self.run_helper(
            "restore", snapshot, "--target-root", str(destination),
            "--include", "Documents/Testfolder",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        restored = destination / "Documents" / "Testfolder" / "example.txt"
        self.assertEqual(restored.read_text(encoding="utf-8"), "restored")
        conflict = self.run_helper(
            "restore", snapshot, "--target-root", str(destination),
            "--include", "Documents/Testfolder",
        )
        self.assertEqual(conflict.returncode, 2)
        self.assertIn("conflicts", conflict.stderr)
        skipped = self.run_helper(
            "restore", snapshot, "--target-root", str(destination),
            "--include", "Documents/Testfolder", "--conflict", "skip",
        )
        self.assertEqual(skipped.returncode, 0, skipped.stderr)
        self.assertEqual(json.loads(skipped.stdout)["conflictsSkipped"], 1)

        home_restore = self.run_helper(
            "restore", snapshot, "--to-home", "--include", "Documents/Testfolder",
        )
        self.assertEqual(home_restore.returncode, 0, home_restore.stderr)
        self.assertEqual(
            (self.home / "Documents" / "Testfolder" / "example.txt").read_text(
                encoding="utf-8"
            ),
            "restored",
        )

    def test_full_snapshot_restore_places_every_root_under_the_chosen_destination(self) -> None:
        self.setup_repository()
        destination = self.root / "complete"
        destination.mkdir()
        restore_environment = {**self.environment, "COZY_PROTECT_RESTORE_DELAY": "0.8"}
        process = subprocess.Popen(
            [str(HELPER), "restore", "a" * 64, "--target-root",
             str(destination), "--all"],
            env=restore_environment,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        time.sleep(0.2)
        progress = self.run_helper("progress")
        self.assertEqual(progress.returncode, 0, progress.stderr)
        progress_value = json.loads(progress.stdout)
        self.assertTrue(progress_value["running"])
        self.assertEqual(progress_value["operation"], "restore")
        self.assertEqual(progress_value["phase"], "downloading")
        self.assertEqual(progress_value["percentDone"], 0.4)
        self.assertEqual(progress_value["filesDone"], 2)
        self.assertNotIn("example.txt", progress.stdout)
        stdout, stderr = process.communicate(timeout=5)
        self.assertEqual(process.returncode, 0, stderr)
        value = json.loads(stdout)
        self.assertTrue(value["fullSnapshot"])
        self.assertEqual(value["selections"], [])
        self.assertEqual(
            (destination / "Documents" / "Testfolder" / "example.txt").read_text(),
            "restored",
        )
        self.assertEqual(
            (destination / "Pictures" / "photo.txt").read_text(), "photo",
        )
        completed_progress = json.loads(self.run_helper("progress").stdout)
        self.assertFalse(completed_progress["running"])
        self.assertEqual(completed_progress["phase"], "placing")
        self.assertEqual(completed_progress["percentDone"], 1.0)
        calls = [json.loads(line)["args"] for line in self.calls.read_text().splitlines()]
        restore_call = next(call for call in reversed(calls) if call[0] == "restore")
        self.assertNotIn("--include", restore_call)
        self.assertIn("--json", restore_call)
        staging = Path(restore_call[restore_call.index("--target") + 1])
        self.assertEqual(staging.parent, destination)
        self.assertTrue(staging.name.startswith(".cozy-restore-"))
        self.assertFalse(staging.exists())
        self.assertEqual(list(self.runtime.glob("cozy-restore-*")), [])

    def test_restore_refuses_insufficient_destination_space_before_download(self) -> None:
        self.setup_repository()
        destination = self.root / "too-small"
        destination.mkdir()
        self.environment["COZY_PROTECT_FAKE_FILE_SIZE"] = str(10**18)
        result = self.run_helper(
            "restore", "a" * 64, "--target-root", str(destination),
            "--include", "Documents/Testfolder",
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("does not have enough free space", result.stderr)
        calls = [json.loads(line)["args"] for line in self.calls.read_text().splitlines()]
        self.assertFalse(any(call[0] == "restore" for call in calls))
        self.assertEqual(list(destination.iterdir()), [])

    def test_failed_restore_cleans_disk_staging_and_never_reports_complete(self) -> None:
        self.setup_repository()
        destination = self.root / "failed"
        destination.mkdir()
        self.environment["COZY_PROTECT_RESTORE_FAIL"] = "1"
        result = self.run_helper(
            "restore", "a" * 64, "--target-root", str(destination),
            "--include", "Documents/Testfolder",
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("could not be staged", result.stderr)
        self.assertEqual(list(destination.iterdir()), [])
        progress = json.loads(self.run_helper("progress").stdout)
        self.assertEqual(progress["outcome"], "failure")
        self.assertEqual(progress["phase"], "downloading")
        self.assertLess(progress["percentDone"], 1.0)

    def test_local_reset_clears_state_and_keyring_but_preserves_remote(self) -> None:
        recovery = self.setup_repository()
        self.assertTrue(self.repository_marker.exists())
        refused = self.run_helper("reset")
        self.assertEqual(refused.returncode, 2)
        result = self.run_helper("reset", "--confirm")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), {
            "reset": True,
            "remoteRepositoryPreserved": True,
            "recoveryRecordsPreserved": True,
        })
        self.assertTrue(recovery.exists())
        self.assertTrue(self.repository_marker.exists())
        self.assertEqual(list(self.secret_root.iterdir()), [])
        self.assertFalse(json.loads(self.run_helper("status").stdout)["configured"])
        connected = self.run_helper("connect", "--recovery-file", str(recovery))
        self.assertEqual(connected.returncode, 0, connected.stderr)
        self.assertTrue(json.loads(self.run_helper("status").stdout)["configured"])

    def test_clear_previews_requires_exact_identity_and_preserves_repository(self) -> None:
        recovery = self.setup_repository()
        plan = self.run_helper("clear", "plan")
        self.assertEqual(plan.returncode, 0, plan.stderr)
        self.assertEqual(json.loads(plan.stdout)["snapshotCount"], 1)
        refused = self.run_helper("clear", "apply", "--confirm", "wrong/path")
        self.assertEqual(refused.returncode, 2)
        self.assertFalse(self.cleared_marker.exists())
        result = self.run_helper(
            "clear", "apply", "--confirm", "cozy-test-bucket/cozy/restic",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertTrue(value["cleared"])
        self.assertEqual(value["snapshotsRemoved"], 1)
        self.assertTrue(value["remoteRepositoryPreserved"])
        self.assertTrue(self.repository_marker.exists())
        self.assertTrue(recovery.exists())
        self.assertEqual(
            json.loads(self.run_helper("snapshots").stdout)["snapshots"], [],
        )
        calls = [json.loads(line)["args"][0] for line in self.calls.read_text().splitlines()]
        self.assertEqual(calls[-5:-1], ["snapshots", "forget", "prune", "check"])

    def test_progress_is_aggregate_private_and_finishes_successfully(self) -> None:
        self.setup_repository()
        selected = self.home / "Documents"
        selected.mkdir()
        self.run_helper("source", "add", str(selected))
        result = self.run_helper("run")
        self.assertEqual(result.returncode, 0, result.stderr)
        progress = self.run_helper("progress")
        self.assertEqual(progress.returncode, 0, progress.stderr)
        value = json.loads(progress.stdout)
        self.assertFalse(value["running"])
        self.assertEqual(value["operation"], "backup")
        self.assertEqual(value["outcome"], "success")
        self.assertEqual(value["percentDone"], 1.0)
        self.assertEqual(value["filesDone"], 1)
        self.assertNotIn("private-name", progress.stdout)
        operation_path = self.state / "cozy-desktop" / "protect-operation.json"
        self.assertEqual(stat.S_IMODE(operation_path.stat().st_mode), 0o600)

    def test_retention_requires_preview_confirmation_and_reapproval_after_edits(self) -> None:
        self.setup_repository()
        configured = self.run_helper(
            "retention", "set", "--keep-hourly", "6", "--keep-daily", "7",
            "--keep-weekly", "4", "--keep-monthly", "6", "--keep-yearly", "1",
        )
        self.assertEqual(configured.returncode, 0, configured.stderr)
        policy = json.loads(configured.stdout)["retention"]
        self.assertFalse(policy["enabled"])
        self.assertTrue(policy["requiresPreview"])

        preview = self.run_helper("retention", "preview")
        self.assertEqual(preview.returncode, 0, preview.stderr)
        plan = json.loads(preview.stdout)
        self.assertEqual(plan["keepCount"], 1)
        self.assertEqual(plan["removeCount"], 1)
        self.assertIsNone(plan["estimatedReclaimedBytes"])
        self.assertFalse(self.cleared_marker.exists())
        self.assertNotIn("private-host", preview.stdout)
        self.assertNotIn("/home/private", preview.stdout)
        preview_token = plan["previewToken"]

        changed_policy = self.run_helper(
            "retention", "set", "--keep-monthly", "7",
        )
        self.assertEqual(changed_policy.returncode, 0, changed_policy.stderr)
        stale = self.run_helper(
            "retention", "apply", "--confirm", "cozy-test-bucket/cozy/restic",
            "--preview-token", preview_token,
        )
        self.assertEqual(stale.returncode, 2)
        self.assertIn("preview changed", stale.stderr)
        refreshed = json.loads(self.run_helper("retention", "preview").stdout)
        preview_token = refreshed["previewToken"]

        refused = self.run_helper(
            "retention", "apply", "--confirm", "wrong/path",
            "--preview-token", preview_token,
        )
        self.assertEqual(refused.returncode, 2)
        self.assertFalse(self.cleared_marker.exists())
        applied = self.run_helper(
            "retention", "apply", "--confirm", "cozy-test-bucket/cozy/restic",
            "--preview-token", preview_token,
        )
        self.assertEqual(applied.returncode, 0, applied.stderr)
        result = json.loads(applied.stdout)
        self.assertTrue(result["enabled"])
        self.assertEqual(result["snapshotsRemoved"], 1)
        self.assertTrue(result["pruned"])
        self.assertTrue(self.cleared_marker.exists())

        edited = self.run_helper("retention", "set", "--keep-monthly", "12")
        self.assertEqual(edited.returncode, 0, edited.stderr)
        self.assertFalse(json.loads(edited.stdout)["retention"]["enabled"])
        disabled = self.run_helper("retention", "disable")
        self.assertEqual(disabled.returncode, 0, disabled.stderr)
        self.assertFalse(json.loads(disabled.stdout)["retention"]["enabled"])

        calls = [json.loads(line)["args"] for line in self.calls.read_text().splitlines()]
        forget_calls = [call for call in calls if call[0] == "forget"]
        self.assertIn("--dry-run", forget_calls[0])
        self.assertIn("--tag", forget_calls[0])
        self.assertIn("--group-by", forget_calls[0])
        self.assertNotIn("--dry-run", forget_calls[-1])

    def test_schedule_waits_then_catches_up_and_prevents_overlap(self) -> None:
        self.environment["COZY_PROTECT_NOW"] = "1000"
        self.setup_repository()
        selected = self.home / "Documents"
        selected.mkdir()
        self.run_helper("source", "add", str(selected))
        scheduled = self.run_helper("schedule", "set", "hourly")
        self.assertEqual(scheduled.returncode, 0, scheduled.stderr)
        self.assertFalse(json.loads(scheduled.stdout)["schedule"]["due"])

        self.environment["COZY_PROTECT_NOW"] = "4599"
        waiting = self.run_helper("daemon", "--once")
        self.assertEqual(json.loads(waiting.stdout)["reason"], "not-due")
        self.environment["COZY_PROTECT_NOW"] = "4600"
        caught_up = self.run_helper("daemon", "--once")
        self.assertEqual(caught_up.returncode, 0, caught_up.stderr)
        self.assertEqual(json.loads(caught_up.stdout)["action"], "completed")
        status = json.loads(self.run_helper("schedule", "status").stdout)["schedule"]
        self.assertEqual(status["lastOutcome"], "success")
        self.assertFalse(status["due"])

        lock_path = self.runtime / "cozy-protect-operation.lock"
        descriptor = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
        try:
            fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
            refused = self.run_helper("run")
        finally:
            fcntl.flock(descriptor, fcntl.LOCK_UN)
            os.close(descriptor)
        self.assertEqual(refused.returncode, 2)
        self.assertIn("Another backup operation", refused.stderr)

    def test_approved_retention_runs_only_after_successful_scheduled_backup(self) -> None:
        self.environment["COZY_PROTECT_NOW"] = "1000"
        self.setup_repository()
        selected = self.home / "Documents"
        selected.mkdir()
        self.run_helper("source", "add", str(selected))
        plan = json.loads(self.run_helper("retention", "preview").stdout)
        applied = self.run_helper(
            "retention", "apply", "--confirm", "cozy-test-bucket/cozy/restic",
            "--preview-token", plan["previewToken"],
        )
        self.assertEqual(applied.returncode, 0, applied.stderr)
        self.run_helper("schedule", "set", "hourly")

        self.environment["COZY_PROTECT_NOW"] = "4600"
        result = self.run_helper("daemon", "--once")
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertEqual(value["action"], "completed")
        self.assertEqual(value["retention"]["action"], "completed")
        self.assertEqual(value["retention"]["snapshotsRemoved"], 1)
        status = json.loads(self.run_helper("retention", "status").stdout)
        self.assertTrue(status["retention"]["enabled"])
        self.assertEqual(status["retention"]["lastOutcome"], "success")


if __name__ == "__main__":
    unittest.main()
