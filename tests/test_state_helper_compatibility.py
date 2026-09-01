from __future__ import annotations

import json
import os
import shutil
import stat
import subprocess
import tempfile
import time
import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
BIN = PROJECT_ROOT / "bin"


class StateHelperCompatibilityTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.config = self.root / "config"
        self.state = self.root / "state"
        self.environment = {
            **os.environ,
            "XDG_CONFIG_HOME": str(self.config),
            "XDG_STATE_HOME": str(self.state),
            "COZY_BATTERY_NOTIFY": "0",
        }

    def tearDown(self) -> None:
        self.temporary.cleanup()

    def run_helper(
        self, helper: str, *arguments: str, environment: dict[str, str] | None = None,
        input_value: str | None = None,
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(BIN / helper), *arguments],
            env=environment or self.environment,
            input=input_value,
            text=True,
            capture_output=True,
            check=False,
            timeout=10,
        )

    def test_bar_schema_and_output_remain_compatible(self) -> None:
        initial = self.run_helper("cozy-bar", "status")
        self.assertEqual(initial.returncode, 0, initial.stderr)
        initial_value = json.loads(initial.stdout)
        self.assertEqual(initial_value["version"], 3)
        self.assertIn("activeApplication", initial_value["primary"])
        self.assertEqual(initial_value["primaryContrast"], "auto")
        changed = self.run_helper(
            "cozy-bar", "replace",
            "--primary", "launcher,clock,battery",
            "--secondary", "clock,media",
        )
        self.assertEqual(changed.returncode, 0, changed.stderr)
        self.assertEqual(
            json.loads(changed.stdout),
            {"version": 3, "primary": ["launcher", "clock", "battery"],
             "secondary": ["clock", "media"],
             "primaryContrast": "auto", "secondaryContrast": "auto"},
        )
        path = self.config / "cozy" / "bar.json"
        self.assertEqual(stat.S_IMODE(path.parent.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
        events = json.loads(
            (self.state / "cozy-desktop" / "events.json").read_text(encoding="utf-8")
        )["events"]
        self.assertEqual(events[-1]["event"], "layout_saved")

    def test_bar_v1_layout_adds_title_only_beside_existing_workspaces(self) -> None:
        path = self.config / "cozy" / "bar.json"
        path.parent.mkdir(parents=True)
        path.write_text(json.dumps({
            "version": 1,
            "primary": ["launcher", "workspaces", "clock"],
            "secondary": ["clock"],
        }), encoding="utf-8")
        result = self.run_helper("cozy-bar", "status")
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertEqual(value["version"], 3)
        self.assertEqual(
            value["primary"],
            ["launcher", "workspaces", "activeApplication", "clock"],
        )
        self.assertEqual(value["secondary"], ["clock"])
        self.assertEqual(value["primaryContrast"], "auto")
        self.assertEqual(value["secondaryContrast"], "auto")

    def test_bar_contrast_is_per_display_and_survives_module_changes(self) -> None:
        changed = self.run_helper("cozy-bar", "contrast", "primary", "light")
        self.assertEqual(changed.returncode, 0, changed.stderr)
        self.assertEqual(json.loads(changed.stdout)["primaryContrast"], "light")
        replaced = self.run_helper(
            "cozy-bar", "replace",
            "--primary", "workspaces,clock",
            "--secondary", "clock",
        )
        self.assertEqual(replaced.returncode, 0, replaced.stderr)
        value = json.loads(replaced.stdout)
        self.assertEqual(value["primaryContrast"], "light")
        self.assertEqual(value["secondaryContrast"], "auto")

    @unittest.skipUnless(shutil.which("magick"), "ImageMagick is unavailable")
    def test_wallpaper_contrast_samples_each_monitor_top_strip(self) -> None:
        light = self.root / "light.png"
        dark = self.root / "dark.png"
        subprocess.run(
            ["magick", "-size", "32x32", "xc:#f3f1ec", str(light)], check=True
        )
        subprocess.run(
            ["magick", "-size", "32x32", "xc:#10151a", str(dark)], check=True
        )
        self.config.mkdir(parents=True, exist_ok=True)
        cozy = self.config / "cozy"
        cozy.mkdir()
        (cozy / "wallpapers.json").write_text(json.dumps({
            "eDP-1": str(light), "DP-1": str(dark)
        }), encoding="utf-8")
        result = self.run_helper("cozy-wallpaper", "contrast")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), {
            "eDP-1": "light", "DP-1": "dark"
        })

    def test_wallpaper_reconcile_clears_only_missing_files(self) -> None:
        valid = self.root / "still-here.png"
        valid.touch()
        missing = self.root / "removed.png"
        cozy = self.config / "cozy"
        cozy.mkdir(parents=True)
        state_path = cozy / "wallpapers.json"
        state_path.write_text(json.dumps({
            "eDP-1": str(missing), "DP-1": str(valid)
        }), encoding="utf-8")
        environment = {**self.environment, "HOME": str(self.root)}

        result = self.run_helper(
            "cozy-wallpaper", "reconcile", environment=environment
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        value = json.loads(result.stdout)
        self.assertEqual(value["selections"], {"DP-1": str(valid)})
        self.assertEqual(value["missing"], [{
            "monitor": "eDP-1", "path": str(missing)
        }])
        self.assertEqual(
            json.loads(state_path.read_text(encoding="utf-8")),
            {"DP-1": str(valid)},
        )
        self.assertEqual(stat.S_IMODE(state_path.stat().st_mode), 0o600)

        settled = self.run_helper(
            "cozy-wallpaper", "reconcile", environment=environment
        )
        self.assertEqual(json.loads(settled.stdout)["missing"], [])

    def test_bar_corruption_is_reported_without_stored_content(self) -> None:
        path = self.config / "cozy" / "bar.json"
        path.parent.mkdir(parents=True)
        path.write_text('{"private":"never-print"', encoding="utf-8")
        result = self.run_helper("cozy-bar", "status")
        self.assertEqual(result.returncode, 2)
        self.assertNotIn("never-print", result.stderr)
        self.assertIn(str(path), result.stderr)

    def test_battery_schema_and_check_state_remain_compatible(self) -> None:
        reset = self.run_helper("cozy-battery", "reset")
        self.assertEqual(reset.returncode, 0, reset.stderr)
        checked = self.run_helper("cozy-battery", "check", "14", "discharging", "3600")
        self.assertEqual(checked.returncode, 0, checked.stderr)
        self.assertEqual(json.loads(checked.stdout), {"notify": True, "band": 1, "percentage": 14})
        path = self.state / "cozy-desktop" / "battery.json"
        self.assertEqual(stat.S_IMODE(path.parent.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
        events = json.loads(
            (self.state / "cozy-desktop" / "events.json").read_text(encoding="utf-8")
        )["events"]
        self.assertEqual(events[-1]["outcome"], "low")
        self.assertNotIn("percentage", events[-1])

    def test_storage_lists_only_removable_media_and_persists_automount(self) -> None:
        fixture = self.root / "lsblk.json"
        fixture.write_text(json.dumps({"blockdevices": [
            {
                "path": "/dev/nvme0n1", "type": "disk", "rm": False,
                "hotplug": False, "tran": "nvme", "children": [{
                    "path": "/dev/nvme0n1p2", "type": "part", "rm": False,
                    "hotplug": False, "fstype": "btrfs", "label": "System",
                    "size": 500_000_000_000, "mountpoints": ["/"],
                }],
            },
            {
                "path": "/dev/sdb", "type": "disk", "rm": True,
                "hotplug": True, "tran": "usb", "children": [{
                    "path": "/dev/sdb1", "type": "part", "rm": True,
                    "hotplug": True, "fstype": "exfat", "label": "PHOTOS",
                    "size": 64_000_000_000, "mountpoints": [None],
                }],
            },
        ]}), encoding="utf-8")
        fake_udisks = self.root / "udisksctl"
        fake_udisks.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        fake_udisks.chmod(0o755)
        environment = {
            **self.environment,
            "COZY_STORAGE_LSBLK_FILE": str(fixture),
            "COZY_STORAGE_UDISKSCTL": str(fake_udisks),
        }

        initial = self.run_helper("cozy-storage", "status", environment=environment)
        self.assertEqual(initial.returncode, 0, initial.stderr)
        value = json.loads(initial.stdout)
        self.assertTrue(value["automount"])
        self.assertEqual(len(value["volumes"]), 1)
        self.assertEqual(value["volumes"][0]["device"], "/dev/sdb1")
        self.assertEqual(value["volumes"][0]["name"], "PHOTOS")
        self.assertEqual(value["volumes"][0]["kind"], "usb")

        changed = self.run_helper(
            "cozy-storage", "automount", "off", environment=environment
        )
        self.assertEqual(changed.returncode, 0, changed.stderr)
        self.assertFalse(json.loads(changed.stdout)["automount"])
        state_path = self.config / "cozy" / "storage.json"
        self.assertEqual(stat.S_IMODE(state_path.parent.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(state_path.stat().st_mode), 0o600)

        internal = self.run_helper(
            "cozy-storage", "mount", "/dev/nvme0n1p2", environment=environment
        )
        self.assertEqual(internal.returncode, 2)
        self.assertIn("no longer attached", internal.stderr)

    def test_storage_safe_remove_unmounts_before_powering_off_parent(self) -> None:
        fixture = self.root / "mounted-lsblk.json"
        fixture.write_text(json.dumps({"blockdevices": [{
            "path": "/dev/sdc", "type": "disk", "rm": True,
            "hotplug": True, "tran": "usb", "children": [{
                "path": "/dev/sdc1", "type": "part", "rm": True,
                "hotplug": True, "fstype": "vfat", "label": "TRANSFER",
                "size": 8_000_000_000,
                "mountpoints": ["/run/media/test/TRANSFER"],
            }, {
                "path": "/dev/sdc2", "type": "part", "rm": True,
                "hotplug": True, "fstype": "vfat", "label": "BOOT_EFI",
                "parttype": "0xef", "size": 32_000_000,
                "mountpoints": ["/run/media/test/BOOT_EFI"],
            }],
        }]}), encoding="utf-8")
        calls = self.root / "udisks-calls.txt"
        fake_udisks = self.root / "udisksctl"
        fake_udisks.write_text(
            "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$COZY_STORAGE_CALLS\"\n",
            encoding="utf-8",
        )
        fake_udisks.chmod(0o755)
        environment = {
            **self.environment,
            "COZY_STORAGE_LSBLK_FILE": str(fixture),
            "COZY_STORAGE_UDISKSCTL": str(fake_udisks),
            "COZY_STORAGE_CALLS": str(calls),
        }
        listed = self.run_helper(
            "cozy-storage", "list", environment=environment
        )
        self.assertEqual(
            [volume["device"] for volume in json.loads(listed.stdout)["volumes"]],
            ["/dev/sdc1"],
        )
        result = self.run_helper(
            "cozy-storage", "eject", "/dev/sdc1", environment=environment
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(json.loads(result.stdout)["safeToRemove"])
        self.assertEqual(calls.read_text(encoding="utf-8").splitlines(), [
            "unmount --block-device /dev/sdc2",
            "unmount --block-device /dev/sdc1",
            "power-off --block-device /dev/sdc",
        ])

    def test_encrypted_storage_unlock_uses_stdin_and_one_stable_volume(self) -> None:
        locked = self.root / "locked.json"
        unlocked = self.root / "unlocked.json"
        mounted = self.root / "mounted.json"
        locked_tree = {"blockdevices": [{
            "path": "/dev/sdb", "type": "disk", "rm": True,
            "hotplug": True, "tran": "usb", "children": [{
                "path": "/dev/sdb1", "type": "part", "rm": True,
                "hotplug": True, "fstype": "crypto_LUKS", "label": "PRIVATE",
                "size": 16_000_000_000, "mountpoints": [None],
            }],
        }]}
        unlocked_tree = {"blockdevices": [{
            "path": "/dev/sdb", "type": "disk", "rm": True,
            "hotplug": True, "tran": "usb", "children": [{
                "path": "/dev/sdb1", "type": "part", "rm": True,
                "hotplug": True, "fstype": "crypto_LUKS", "label": "PRIVATE",
                "size": 16_000_000_000, "mountpoints": [None], "children": [{
                    "path": "/dev/dm-0", "type": "crypt", "fstype": "ext4",
                    "label": "PRIVATE", "size": 15_900_000_000,
                    "mountpoints": [None],
                }],
            }],
        }]}
        locked.write_text(json.dumps(locked_tree), encoding="utf-8")
        unlocked.write_text(json.dumps(unlocked_tree), encoding="utf-8")
        mounted_tree = json.loads(json.dumps(unlocked_tree))
        mounted_tree["blockdevices"][0]["children"][0]["children"][0][
            "mountpoints"
        ] = ["/run/media/test/PRIVATE"]
        mounted.write_text(json.dumps(mounted_tree), encoding="utf-8")
        fixture = self.root / "current.json"
        shutil.copyfile(locked, fixture)
        calls = self.root / "udisks-calls"
        fake_udisks = self.root / "udisksctl"
        fake_udisks.write_text(
            "#!/bin/sh\n"
            "printf '%s\\n' \"$*\" >> \"$COZY_TEST_CALLS\"\n"
            "if [ \"$1\" = unlock ]; then\n"
            "  secret=$(dd bs=4096 count=1 2>/dev/null)\n"
            "  if [ \"$secret\" != 'correct horse' ]; then\n"
            "    printf 'incorrect passphrase: %s\\n' \"$secret\" >&2\n"
            "    exit 2\n"
            "  fi\n"
            "  cp \"$COZY_TEST_UNLOCKED\" \"$COZY_STORAGE_LSBLK_FILE\"\n"
            "  printf 'Unlocked /dev/sdb1 as /dev/dm-0.\\n'\n"
            "elif [ \"$1\" = mount ]; then\n"
            "  cp \"$COZY_TEST_MOUNTED\" \"$COZY_STORAGE_LSBLK_FILE\"\n"
            "  printf 'Mounted /dev/dm-0 at /run/media/test/PRIVATE.\\n'\n"
            "fi\n",
            encoding="utf-8",
        )
        fake_udisks.chmod(0o755)
        environment = {
            **self.environment,
            "COZY_STORAGE_LSBLK_FILE": str(fixture),
            "COZY_STORAGE_UDISKSCTL": str(fake_udisks),
            "COZY_TEST_CALLS": str(calls),
            "COZY_TEST_UNLOCKED": str(unlocked),
            "COZY_TEST_MOUNTED": str(mounted),
        }

        before = self.run_helper("cozy-storage", "status", environment=environment)
        before_volume = json.loads(before.stdout)["volumes"][0]
        self.assertTrue(before_volume["encrypted"])
        self.assertFalse(before_volume["unlocked"])

        secret = "correct horse"
        result = self.run_helper(
            "cozy-storage", "unlock", "/dev/sdb1",
            environment=environment, input_value=secret + "\n",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn(secret, result.stdout + result.stderr)
        value = json.loads(result.stdout)
        self.assertTrue(value["unlocked"])
        self.assertTrue(value["mounted"])
        after_volumes = json.loads(self.run_helper(
            "cozy-storage", "status", environment=environment
        ).stdout)["volumes"]
        self.assertEqual(len(after_volumes), 1)
        self.assertEqual(after_volumes[0]["device"], "/dev/sdb1")
        self.assertEqual(after_volumes[0]["mappedDevice"], "/dev/dm-0")

        recorded = calls.read_text(encoding="utf-8")
        self.assertIn(
            "unlock --block-device /dev/sdb1 --key-file /proc/self/fd/0", recorded
        )
        self.assertIn("mount --block-device /dev/dm-0", recorded)
        self.assertNotIn(secret, recorded)

        ejected = self.run_helper(
            "cozy-storage", "eject", "/dev/sdb1", environment=environment
        )
        self.assertEqual(ejected.returncode, 0, ejected.stderr)
        action_lines = calls.read_text(encoding="utf-8").splitlines()
        self.assertLess(
            action_lines.index("unmount --block-device /dev/dm-0"),
            action_lines.index("lock --block-device /dev/sdb1"),
        )
        self.assertLess(
            action_lines.index("lock --block-device /dev/sdb1"),
            action_lines.index("power-off --block-device /dev/sdb"),
        )

        shutil.copyfile(locked, fixture)
        rejected_secret = "never-print-this"
        rejected = self.run_helper(
            "cozy-storage", "unlock", "/dev/sdb1",
            environment=environment, input_value=rejected_secret + "\n",
        )
        self.assertEqual(rejected.returncode, 2)
        self.assertIn("passphrase was not accepted", rejected.stderr)
        self.assertNotIn(rejected_secret, rejected.stdout + rejected.stderr)

        partial = self.run_helper(
            "cozy-storage", "unlock", "/dev/sdb1", "--open",
            environment={
                **environment,
                "COZY_STORAGE_THUNAR": str(self.root / "missing-thunar"),
                "COZY_STORAGE_XDG_OPEN": str(self.root / "missing-xdg-open"),
            },
            input_value=secret + "\n",
        )
        self.assertEqual(partial.returncode, 0, partial.stderr)
        partial_value = json.loads(partial.stdout)
        self.assertTrue(partial_value["unlocked"])
        self.assertIn("file manager could not be opened", partial_value["warning"])
        self.assertNotIn(secret, partial.stdout + partial.stderr)

    def test_storage_open_uses_thunar_instead_of_generic_directory_handler(self) -> None:
        fixture = self.root / "open-lsblk.json"
        fixture.write_text(json.dumps({"blockdevices": [{
            "path": "/dev/sdd", "type": "disk", "rm": True,
            "hotplug": True, "tran": "usb", "children": [{
                "path": "/dev/sdd1", "type": "part", "rm": True,
                "hotplug": True, "fstype": "exfat", "label": "WORK",
                "size": 16_000_000_000,
                "mountpoints": ["/run/media/test/WORK"],
            }],
        }]}), encoding="utf-8")
        calls = self.root / "thunar-calls.txt"
        fake_udisks = self.root / "udisksctl"
        fake_udisks.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        fake_udisks.chmod(0o755)
        fake_thunar = self.root / "thunar"
        fake_thunar.write_text(
            "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$COZY_STORAGE_CALLS\"\n",
            encoding="utf-8",
        )
        fake_thunar.chmod(0o755)
        environment = {
            **self.environment,
            "COZY_STORAGE_LSBLK_FILE": str(fixture),
            "COZY_STORAGE_UDISKSCTL": str(fake_udisks),
            "COZY_STORAGE_THUNAR": str(fake_thunar),
            "COZY_STORAGE_CALLS": str(calls),
        }
        result = self.run_helper(
            "cozy-storage", "open", "/dev/sdd1", environment=environment
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        for _ in range(20):
            if calls.exists():
                break
            time.sleep(0.02)
        self.assertEqual(
            calls.read_text(encoding="utf-8").strip(), "/run/media/test/WORK"
        )

    def test_busy_storage_reports_only_bounded_application_names(self) -> None:
        fixture = self.root / "busy-lsblk.json"
        fixture.write_text(json.dumps({"blockdevices": [{
            "path": "/dev/sde", "type": "disk", "rm": True,
            "hotplug": True, "tran": "usb", "children": [{
                "path": "/dev/sde1", "type": "part", "rm": True,
                "hotplug": True, "fstype": "exfat", "label": "BUSY",
                "size": 8_000_000_000,
                "mountpoints": ["/run/media/test/BUSY"],
            }],
        }]}), encoding="utf-8")
        fake_udisks = self.root / "udisksctl"
        fake_udisks.write_text(
            "#!/bin/sh\nprintf 'target is busy: private-file.txt\\n' >&2\nexit 1\n",
            encoding="utf-8",
        )
        fake_udisks.chmod(0o755)
        fake_fuser = self.root / "fuser"
        fake_fuser.write_text("#!/bin/sh\nprintf '101 202 303 404\\n'\n", encoding="utf-8")
        fake_fuser.chmod(0o755)
        proc_root = self.root / "proc"
        for pid, name in (("101", "Thunar"), ("202", "kitty"),
                          ("303", "vlc"), ("404", "fourth-app")):
            (proc_root / pid).mkdir(parents=True)
            (proc_root / pid / "comm").write_text(name + "\n", encoding="utf-8")
        result = self.run_helper(
            "cozy-storage", "eject", "/dev/sde1",
            environment={
                **self.environment,
                "COZY_STORAGE_LSBLK_FILE": str(fixture),
                "COZY_STORAGE_UDISKSCTL": str(fake_udisks),
                "COZY_STORAGE_FUSER": str(fake_fuser),
                "COZY_STORAGE_PROC_ROOT": str(proc_root),
            },
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("Close Thunar, kitty, and vlc", result.stderr)
        self.assertNotIn("fourth-app", result.stderr)
        self.assertNotIn("private-file.txt", result.stderr)
        self.assertNotRegex(result.stderr, r"\b(?:101|202|303|404)\b")

    def test_mtp_phone_mounts_by_live_id_and_opens_only_in_thunar(self) -> None:
        block_fixture = self.root / "empty-blocks.json"
        block_fixture.write_text('{"blockdevices":[]}', encoding="utf-8")
        unmounted_fixture = self.root / "phones-unmounted.json"
        mounted_fixture = self.root / "phones-mounted.json"
        empty_fixture = self.root / "phones-empty.json"
        current_fixture = self.root / "phones-current.json"
        activation_uri = "mtp://[usb:001,009]/"
        unmounted_fixture.write_text(json.dumps({"phones": [{
            "name": "Pixel Test", "activationUri": activation_uri,
            "mountUri": "", "mounted": False, "canMount": True,
        }, {
            "name": "Rejected URI", "activationUri": "https://example.test/private",
            "mounted": False, "canMount": True,
        }]}), encoding="utf-8")
        mounted_fixture.write_text(json.dumps({"phones": [{
            "name": "Pixel Test", "activationUri": activation_uri,
            "mountUri": activation_uri, "mounted": True, "canMount": False,
        }]}), encoding="utf-8")
        empty_fixture.write_text('{"phones":[]}', encoding="utf-8")
        shutil.copyfile(unmounted_fixture, current_fixture)
        gio_calls = self.root / "gio-calls"
        thunar_calls = self.root / "thunar-calls"
        fake_gio = self.root / "gio"
        fake_gio.write_text(
            "#!/bin/sh\n"
            "printf '%s\\n' \"$*\" >> \"$COZY_TEST_GIO_CALLS\"\n"
            "if [ \"${COZY_TEST_GIO_FAIL:-0}\" = 1 ]; then\n"
            "  printf 'Unable to open raw device: permission denied\\n' >&2\n"
            "  exit 2\n"
            "fi\n"
            "if [ \"${COZY_TEST_GIO_DISCONNECT:-0}\" = 1 ]; then\n"
            "  cp \"$COZY_TEST_MTP_EMPTY\" \"$COZY_STORAGE_MTP_FILE\"\n"
            "else\n"
            "  cp \"$COZY_TEST_MTP_MOUNTED\" \"$COZY_STORAGE_MTP_FILE\"\n"
            "fi\n",
            encoding="utf-8",
        )
        fake_gio.chmod(0o755)
        fake_thunar = self.root / "thunar"
        fake_thunar.write_text(
            "#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"$COZY_TEST_THUNAR_CALLS\"\n",
            encoding="utf-8",
        )
        fake_thunar.chmod(0o755)
        environment = {
            **self.environment,
            "COZY_STORAGE_LSBLK_FILE": str(block_fixture),
            "COZY_STORAGE_UDISKSCTL": str(self.root / "unused-udisksctl"),
            "COZY_STORAGE_MTP_FILE": str(current_fixture),
            "COZY_STORAGE_GIO": str(fake_gio),
            "COZY_STORAGE_THUNAR": str(fake_thunar),
            "COZY_TEST_MTP_MOUNTED": str(mounted_fixture),
            "COZY_TEST_MTP_EMPTY": str(empty_fixture),
            "COZY_TEST_GIO_CALLS": str(gio_calls),
            "COZY_TEST_THUNAR_CALLS": str(thunar_calls),
        }

        status_result = self.run_helper(
            "cozy-storage", "status", environment=environment
        )
        self.assertEqual(status_result.returncode, 0, status_result.stderr)
        status_value = json.loads(status_result.stdout)
        self.assertTrue(status_value["mtpAvailable"])
        self.assertEqual(len(status_value["phones"]), 1)
        phone = status_value["phones"][0]
        self.assertEqual(phone["name"], "Pixel Test")
        self.assertRegex(phone["id"], r"^[0-9a-f]{16}$")

        opened = self.run_helper(
            "cozy-storage", "open-phone", phone["id"], environment=environment
        )
        self.assertEqual(opened.returncode, 0, opened.stderr)
        self.assertTrue(json.loads(opened.stdout)["opened"])
        self.assertEqual(
            gio_calls.read_text(encoding="utf-8").strip(), f"mount {activation_uri}"
        )
        for _ in range(20):
            if thunar_calls.exists():
                break
            time.sleep(0.025)
        self.assertEqual(thunar_calls.read_text(encoding="utf-8").strip(), activation_uri)

        invalid = self.run_helper(
            "cozy-storage", "open-phone", "../../not-a-phone", environment=environment
        )
        self.assertEqual(invalid.returncode, 2)
        self.assertIn("identifier is invalid", invalid.stderr)

        shutil.copyfile(unmounted_fixture, current_fixture)
        denied = self.run_helper(
            "cozy-storage", "open-phone", phone["id"],
            environment={**environment, "COZY_TEST_GIO_FAIL": "1"},
        )
        self.assertEqual(denied.returncode, 2)
        self.assertIn("Unlock the phone, choose File transfer", denied.stderr)

        shutil.copyfile(unmounted_fixture, current_fixture)
        disconnected = self.run_helper(
            "cozy-storage", "open-phone", phone["id"],
            environment={**environment, "COZY_TEST_GIO_DISCONNECT": "1"},
        )
        self.assertEqual(disconnected.returncode, 2)
        self.assertIn("no longer connected", disconnected.stderr)

    def test_automatic_game_activation_and_restoration_remain_compatible(self) -> None:
        cozy = self.config / "cozy"
        cozy.mkdir(parents=True)
        (cozy / "window-rules.json").write_text(json.dumps({
            "version": 1,
            "rules": [{"id": "fixture", "name": "Fixture Game",
                       "class": "^FixtureGame$", "workspace": 5,
                       "game": True, "autoGame": True}],
        }), encoding="utf-8")
        (cozy / "mode.json").write_text(
            json.dumps({"mode": "cozy", "quiet_before_mode": False}), encoding="utf-8"
        )
        clients = self.root / "clients.json"
        clients.write_text('[{"class":"FixtureGame","mapped":true}]', encoding="utf-8")
        environment = {
            **self.environment,
            "COZY_GAME_CLIENTS_FILE": str(clients),
            "COZY_GAME_NO_APPLY": "1",
        }
        active = self.run_helper("cozy-game-auto", "reconcile", environment=environment)
        self.assertEqual(active.returncode, 0, active.stderr)
        self.assertTrue(json.loads(active.stdout)["engaged"])
        clients.write_text("[]", encoding="utf-8")
        restored = self.run_helper("cozy-game-auto", "reconcile", environment=environment)
        self.assertEqual(restored.returncode, 0, restored.stderr)
        self.assertEqual(json.loads(restored.stdout)["mode"], "cozy")
        path = cozy / "game-auto.json"
        self.assertEqual(stat.S_IMODE(cozy.stat().st_mode), 0o700)
        self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
        events = json.loads(
            (self.state / "cozy-desktop" / "events.json").read_text(encoding="utf-8")
        )["events"]
        self.assertEqual(
            [value["event"] for value in events],
            ["automatic_engaged", "automatic_restored"],
        )


if __name__ == "__main__":
    unittest.main()
