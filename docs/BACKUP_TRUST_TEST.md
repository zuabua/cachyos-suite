# Cozy Protect pre-data trust test

Use this acceptance test before entrusting irreplaceable files to Cozy Protect.
It exercises the actual computer, keyring, network, Backblaze bucket, Restic
repository, CLI, graphical controls, recovery record, restores, scheduling, and
retention. Automated tests are necessary, but only a real restore proves that
this installation can recover data from this repository.

Do not use a production bucket, repository path, application key, recovery
record, or irreplaceable source during this test. These steps deliberately
remove snapshots and finish by destroying the disposable repository.

## Pass criteria

Do not move to real data until all of these are true:

- Setup, two or more backups, snapshot listing, and `check --read-data` succeed.
- Full alternate-root restores include every represented root and match saved
  source generations byte for byte.
- Exact subfolder/file selection and home-relative placement work.
- Fail, skip, and replace collision policies behave exactly as documented.
- A missing source is not recreated and cannot produce a misleading empty backup.
- Local reset removes the keyring credentials, reconnecting from the recovery
  record works, and the remote snapshots still restore afterward.
- An interrupted operation leaves the repository healthy.
- A real scheduled backup or catch-up completes in a desktop session.
- Retention preview identifies the exact removals, confirmation is bound to that
  preview, retained data restores, and an edited policy requires approval again.
- The graphical page completes the same essential backup, browse, restore, and
  retention workflow without exposing secrets or overflowing controls.
- The recovery password and connection fields exist in a password manager that
  is available independently of the backed-up computer.

## 1. Prepare an isolated test

In Backblaze, create a private disposable bucket such as
`yourname-cozy-protect-test`. Object Lock must be disabled. Default SSE-B2
encryption may be enabled or disabled because Restic encrypts locally either
way. Create a read/write application key restricted to this bucket. It needs
list, read, write, and delete access.

Record the bucket's exact HTTPS S3 endpoint. Use a repository path that will
never be reused for real data, such as `acceptance/restic`.

Confirm the machine and desktop keyring are ready:

```bash
cozy doctor
restic version
secret-tool --version
cozy protect status
```

If `cozy protect status` says a repository is already configured, stop. Do not
disconnect it until you have established whether it contains real backups.

Create an explicit test workspace and a private recovery directory:

```bash
export COZY_TEST_ROOT="$HOME/CozyProtectTest"
export COZY_TEST_SECOND="$HOME/CozyProtectSecondRoot"
export COZY_TEST_RESTORE="$HOME/CozyProtectRestore"
export COZY_TEST_RECOVERY="$HOME/.local/share/cozy-protect-acceptance"
mkdir -p "$COZY_TEST_ROOT/source/subfolder" "$COZY_TEST_ROOT/source/empty"
mkdir -p "$COZY_TEST_RECOVERY"
chmod 700 "$COZY_TEST_RECOVERY"
```

Create varied, disposable content:

```bash
printf 'generation one\n' > "$COZY_TEST_ROOT/source/plain.txt"
printf 'spaces are valid\n' > "$COZY_TEST_ROOT/source/subfolder/file with spaces.txt"
printf 'unicode is valid\n' > "$COZY_TEST_ROOT/source/subfolder/日本語.txt"
printf 'hidden\n' > "$COZY_TEST_ROOT/source/.hidden"
printf '#!/bin/sh\nexit 0\n' > "$COZY_TEST_ROOT/source/executable.sh"
chmod 750 "$COZY_TEST_ROOT/source/executable.sh"
ln -s plain.txt "$COZY_TEST_ROOT/source/plain-link"
dd if=/dev/urandom of="$COZY_TEST_ROOT/source/random.bin" bs=1M count=8 status=progress
```

Save a content manifest outside the selected source:

```bash
(cd "$COZY_TEST_ROOT/source" && find . -type f -print0 | sort -z | xargs -0 sha256sum) \
  > "$COZY_TEST_ROOT/generation-1.sha256"
```

## 2. Create and inspect the repository

Initialize the disposable B2 repository:

```bash
cozy protect setup --interactive \
  --recovery-file "$COZY_TEST_RECOVERY/cozy-recovery.json"
```

Use the test endpoint, bucket, `acceptance/restic`, application-key ID, and
secret application key. Leave the repository password empty so Cozy generates
one.

Verify local privacy boundaries:

```bash
stat -c '%a %U %n' "$COZY_TEST_RECOVERY" \
  "$COZY_TEST_RECOVERY/cozy-recovery.json" \
  "$HOME/.config/cozy/protect.json"
secret-tool lookup application cozy-protect profile default \
  kind b2-application-key >/dev/null
secret-tool lookup application cozy-protect profile default \
  kind repository-password >/dev/null
cozy protect status
cozy protect source list
```

The directory should be `700`; both JSON files should be `600`; both
`secret-tool` lookups should exit successfully without printing because output
is redirected; status should be configured but not ready; and the source list
must be empty. Inspect `~/.config/cozy/protect.json`: the endpoint, bucket,
repository path, key ID, schedule, and policy may be present, but neither the
secret application key nor repository password may appear.

Copy every recovery-record field into your password manager now. Confirm that
you can read it from another trusted device or the password manager's recovery
mechanism. Keep the exported record until this acceptance test is finished.

## 3. Validate source safety and make generation one

Missing sources must be rejected and never created:

```bash
cozy protect source add "$HOME/ThisFolderMustNotExist"
test ! -e "$HOME/ThisFolderMustNotExist"
```

The first command must fail and the second must succeed silently.

Add only the explicit fixture and verify overlap protection:

```bash
cozy protect source add "$COZY_TEST_ROOT/source"
cozy protect source add "$COZY_TEST_ROOT"
cozy protect source list
```

The parent addition must fail because it overlaps the selected child. Run the
first backup:

```bash
cozy protect run
cozy protect snapshots
cozy protect check
```

Save the complete first snapshot ID as `SNAPSHOT_1`. Do not use an ID from an
example in this document.

```bash
export SNAPSHOT_1='paste-the-first-complete-snapshot-id-here'
cozy protect files "$SNAPSHOT_1"
```

The listing should contain `CozyProtectTest/source`, including the hidden file,
empty directory, Unicode name, symlink, and nested files. It must not expose the
original hostname or an absolute `/home/username` prefix.

## 4. Make and verify a changed generation

Change, add, delete, and rename content:

```bash
printf 'generation two with a small edit\n' > "$COZY_TEST_ROOT/source/plain.txt"
printf 'new file\n' > "$COZY_TEST_ROOT/source/subfolder/new.txt"
mv "$COZY_TEST_ROOT/source/.hidden" "$COZY_TEST_ROOT/source/.renamed-hidden"
rm "$COZY_TEST_ROOT/source/subfolder/file with spaces.txt"
cozy protect run
cozy protect snapshots
```

Save the newest complete ID as `SNAPSHOT_2`, then save its manifest:

```bash
export SNAPSHOT_2='paste-the-newest-complete-snapshot-id-here'
(cd "$COZY_TEST_ROOT/source" && find . -type f -print0 | sort -z | xargs -0 sha256sum) \
  > "$COZY_TEST_ROOT/generation-2.sha256"
```

The backup summary should report changed/new files while unchanged content is
deduplicated. B2 usage does not need to equal the source byte count because
compression, encryption, repository metadata, and pack layout all contribute.

## 5. Prove both generations restore exactly

Restore generation one beneath a new alternate root:

```bash
mkdir -p "$COZY_TEST_RESTORE/generation-1"
cozy protect restore "$SNAPSHOT_1" \
  --target-root "$COZY_TEST_RESTORE/generation-1" \
  --include CozyProtectTest/source
(cd "$COZY_TEST_RESTORE/generation-1/CozyProtectTest/source" \
  && sha256sum --check "$COZY_TEST_ROOT/generation-1.sha256")
test "$(readlink "$COZY_TEST_RESTORE/generation-1/CozyProtectTest/source/plain-link")" \
  = 'plain.txt'
test -d "$COZY_TEST_RESTORE/generation-1/CozyProtectTest/source/empty"
test "$(stat -c '%a' \
  "$COZY_TEST_RESTORE/generation-1/CozyProtectTest/source/executable.sh")" = '750'
```

Every checksum must say `OK`; the relative symlink, empty directory, and
executable permissions must also pass their silent tests. Generation one
intentionally differs from the live source by this point.

Restore and compare generation two:

```bash
mkdir -p "$COZY_TEST_RESTORE/generation-2"
cozy protect restore "$SNAPSHOT_2" \
  --target-root "$COZY_TEST_RESTORE/generation-2" \
  --include CozyProtectTest/source
(cd "$COZY_TEST_RESTORE/generation-2/CozyProtectTest/source" \
  && sha256sum --check "$COZY_TEST_ROOT/generation-2.sha256")
diff -r --no-dereference -- "$COZY_TEST_ROOT/source" \
  "$COZY_TEST_RESTORE/generation-2/CozyProtectTest/source"
```

Checksums must all report `OK`, and `diff` must print nothing and exit zero.
Also verify that generation one's deleted file exists only in the first restore
and generation two's new file exists only in the second.

## 6. Test exact selections and conflicts

First prove that the one-action full restore includes multiple configured root
folders. Add a second disposable root and capture a new snapshot:

```bash
mkdir -p "$COZY_TEST_SECOND"
printf 'second root\n' > "$COZY_TEST_SECOND/second.txt"
cozy protect source add "$COZY_TEST_SECOND"
cozy protect run
cozy protect snapshots
export SNAPSHOT_FULL='paste-the-newest-complete-snapshot-id-here'
mkdir -p "$COZY_TEST_RESTORE/full"
cozy protect restore "$SNAPSHOT_FULL" \
  --target-root "$COZY_TEST_RESTORE/full" --all
diff -r --no-dereference -- "$COZY_TEST_ROOT/source" \
  "$COZY_TEST_RESTORE/full/CozyProtectTest/source"
diff -r --no-dereference -- "$COZY_TEST_SECOND" \
  "$COZY_TEST_RESTORE/full/CozyProtectSecondRoot"
```

Both comparisons must be silent. No per-root `--include` selection should be
necessary.

Restore only the nested subfolder:

```bash
mkdir -p "$COZY_TEST_RESTORE/selective"
cozy protect restore "$SNAPSHOT_2" \
  --target-root "$COZY_TEST_RESTORE/selective" \
  --include CozyProtectTest/source/subfolder
find "$COZY_TEST_RESTORE/selective" -print
```

Nothing outside that subtree should appear. Then exercise collisions against
the same destination:

```bash
cozy protect restore "$SNAPSHOT_2" \
  --target-root "$COZY_TEST_RESTORE/selective" \
  --include CozyProtectTest/source/subfolder
printf 'local collision\n' \
  > "$COZY_TEST_RESTORE/selective/CozyProtectTest/source/subfolder/new.txt"
cozy protect restore "$SNAPSHOT_2" \
  --target-root "$COZY_TEST_RESTORE/selective" \
  --include CozyProtectTest/source/subfolder --conflict skip
grep -Fx 'local collision' \
  "$COZY_TEST_RESTORE/selective/CozyProtectTest/source/subfolder/new.txt"
cozy protect restore "$SNAPSHOT_2" \
  --target-root "$COZY_TEST_RESTORE/selective" \
  --include CozyProtectTest/source/subfolder --conflict replace
grep -Fx 'new file' \
  "$COZY_TEST_RESTORE/selective/CozyProtectTest/source/subfolder/new.txt"
```

The first repeat must fail safely. Skip must retain `local collision`; replace
must restore `new file`. Unrelated files in the target must remain untouched.

Test original-home rebasing without overwriting the live fixture:

```bash
mv "$COZY_TEST_ROOT/source" "$COZY_TEST_ROOT/source-original"
cozy protect restore "$SNAPSHOT_2" --to-home \
  --include CozyProtectTest/source
diff -r --no-dereference -- "$COZY_TEST_ROOT/source-original" \
  "$COZY_TEST_ROOT/source"
rm -rf -- "$COZY_TEST_ROOT/source"
mv "$COZY_TEST_ROOT/source-original" "$COZY_TEST_ROOT/source"
```

Review both paths carefully before the `rm -rf`. The `diff` must be silent.

### Optional large-restore boundary

Before trusting a large repository, add an incompressible disposable file whose
size makes the complete snapshot larger than `$XDG_RUNTIME_DIR`, if the upload
and B2 download cost is acceptable. Back it up, perform `--all` into a new empty
alternate root, and compare its checksum. The restore must use destination-disk
space rather than runtime memory, refuse before downloading if there is not
room for both staged and placed copies, and remove its hidden
`.cozy-restore-*` directory after either success or failure.

## 7. Test missing-source behavior

Temporarily make one source unavailable. The other source should still back up:

```bash
mv "$COZY_TEST_ROOT/source" "$COZY_TEST_ROOT/source-offline"
cozy protect status
cozy protect run
test ! -e "$COZY_TEST_ROOT/source"
mv "$COZY_TEST_SECOND" "$COZY_TEST_SECOND-offline"
cozy protect run
test ! -e "$COZY_TEST_SECOND"
mv "$COZY_TEST_SECOND-offline" "$COZY_TEST_SECOND"
mv "$COZY_TEST_ROOT/source-offline" "$COZY_TEST_ROOT/source"
```

Status must mark the first source unavailable while the first backup succeeds
with the available sibling. After both are unavailable, backup must fail and
Cozy must recreate neither path. Restore both fixture names afterward.

## 8. Simulate losing this computer's local backup state

This is the critical disaster-recovery test:

```bash
cozy protect reset --confirm
cozy protect status
cozy protect snapshots
```

Status must be disconnected, both keyring entries must be gone, and snapshot
access must fail locally. The B2 repository and recovery record must remain.

Reconnect solely from the exported recovery record:

```bash
cozy protect connect \
  --recovery-file "$COZY_TEST_RECOVERY/cozy-recovery.json"
cozy protect snapshots
cozy protect source list
cozy protect check --read-data
```

Snapshots must return, the local source list must intentionally be empty, and
the full stored-data verification must succeed. Perform one more restore of
`SNAPSHOT_2` to a newly created empty root and verify its checksums again. Then
re-add the local source:

```bash
cozy protect source add "$COZY_TEST_ROOT/source"
```

Do not delete the recovery export yet.

## 9. Test interruption and locking

Add enough disposable changed data to give yourself time to interrupt:

```bash
dd if=/dev/urandom of="$COZY_TEST_ROOT/source/interruption.bin" \
  bs=1M count=128 status=progress
cozy protect run
```

Press `Ctrl+C` while it is uploading. Then run:

```bash
cozy protect progress
cozy protect check
cozy protect run
cozy protect check --read-data
```

The abandoned operation must not remain permanently “running”; the repository
must check successfully; retry must complete; and the final full read must
succeed. While a long backup or full check is active, try `cozy protect run` in
another terminal. The second mutating operation must refuse to overlap.

If the first upload finishes before interruption, enlarge only the disposable
file and repeat. Remember that this consumes test-bucket transfer and storage.

## 10. Test the graphical workflow

Open Cozy Settings → Backup, or run:

```bash
cozy settings backup
```

Verify all of the following manually:

- The repository destination is correct and secrets are never displayed.
- Sources show accurate available/unavailable state and can be added/removed.
- **Back up now** completes and aggregate progress contains no filenames.
- A snapshot opens, filtering finds the Unicode and nested files, and selecting
  a folder does not silently select unrelated siblings.
- An alternate-root restore requires review and a second confirmation.
- The restore confirmation bar shows live **Downloading snapshot** and
  **Placing restored files** phases with aggregate percentage, item, and byte
  progress. It must never display a restored filename.
- Long labels remain within their buttons at your normal scale and window size.
- The Compact, Balanced, and Extended retention presets fit and clearly show
  that saving a changed policy disables cleanup pending a fresh preview.
- Preview shows every snapshot chosen for removal in a scrollable list.
- Disconnect requires confirmation and clearly says remote data is preserved.

Use a disposable restore root for the GUI restore and compare it with the CLI
fixture as above.

## 11. Test real scheduling and catch-up

In Backup Settings, enable **Hourly**. It must not immediately upload merely
because you enabled it. Leave the desktop session active for an hour, or put the
machine to sleep/offline across the due time and return afterward. Verify:

```bash
cozy protect schedule status
cozy protect snapshots
cozy protect progress
```

The watcher should run or catch up once, record a successful outcome, and show
a new snapshot. Successful notifications should be quiet and path-free. To test
failure notification safely, temporarily rename the only test source across a
due time; Cozy should report attention without naming the path and must not
create an empty snapshot. Restore the source name and allow the 15-minute retry.

Return to manual mode if you do not want to wait during later test cleanup:

```bash
cozy protect schedule set off
```

Simulated clock, retry, singleton-watcher, and overlap cases are also covered by
the repository's automated suite; this section validates the real session.

## 12. Test retention without risking real history

Create at least five disposable snapshots by changing a small fixture file and
running `cozy protect run` each time. Record the newest snapshot ID and verify a
restore before continuing.

Set a compact custom policy. Saving it must leave automation disabled:

```bash
cozy protect retention set \
  --keep-hourly 1 --keep-daily 1 --keep-weekly 1 \
  --keep-monthly 1 --keep-yearly 1
cozy protect retention status
cozy protect retention preview
```

The preview is a dry run. It prints the exact sanitized keep/remove lists, the
repository identity, and a 64-character `previewToken`; it must not change
`cozy protect snapshots`. First prove stale reviews are rejected: copy this
token, change the fixture, run another backup, and attempt apply with the old
token. It must fail with a changed-preview message and remove nothing. Run
`retention preview` again, then copy the fresh exact identity and token:

```bash
cozy protect retention apply \
  --confirm 'your-test-bucket/acceptance/restic' \
  --preview-token 'paste-the-preview-token-here'
```

If a backup or policy change occurred after preview, apply must refuse and ask
for a new preview. Otherwise it removes only expired `cozy-protect` snapshots,
prunes unreferenced chunks, checks the repository, and enables cleanup after
future successful scheduled backups.

Verify the newest retained snapshot still restores and passes checksums:

```bash
cozy protect snapshots
cozy protect check --read-data
```

Now edit one policy count and confirm automatic cleanup becomes disabled until
another preview and confirmed apply:

```bash
cozy protect retention set --keep-monthly 2
cozy protect retention status
cozy protect retention disable
```

The Settings page provides the same flow with preset policies. Retention counts
overlap: one snapshot may satisfy hourly, daily, weekly, monthly, and yearly
rules, so kept totals are usually lower than the sum. Restic cannot know exact
reclaimed bytes until pruning because chunks are shared across snapshots.

Finally prove the approved policy is connected to scheduling. Enable Hourly,
record retention's `lastRunAt`, change a small fixture file, and let the next
scheduled backup run or catch up. The backup must succeed and retention's run
time/outcome must advance afterward. Repeat across a due time with the only
source temporarily unavailable: backup must fail, no snapshot may be created,
and retention's prior successful `lastRunAt` must not advance. Restore the
source and allow the retry to succeed, then return the schedule to Off.

## 13. Optional credential-rotation drill

Only do this after the recovery-file reconnection test. Revoke the disposable
B2 application key in Backblaze and verify repository commands fail with a
fixed Cozy error that does not echo backend credentials. Create a replacement
bucket-scoped read/write key, run `cozy protect reset --confirm`, and reconnect
with `cozy protect connect --interactive` using the same endpoint, bucket,
repository path, and repository password plus the new B2 credentials.

The old recovery export now contains a revoked B2 key. Update the application
key fields in your password-manager record; never change the repository
password. Verify `snapshots`, `check --read-data`, and a restore once more.

## 14. Final destructive cleanup of the test only

Confirm that every remaining snapshot is disposable and the printed repository
identity is the test prefix:

```bash
cozy protect clear plan
cozy protect clear apply \
  --confirm 'your-test-bucket/acceptance/restic'
cozy protect snapshots
cozy protect check
```

The snapshot list must be empty while the repository itself remains healthy.
Then disconnect locally:

```bash
cozy protect reset --confirm
```

In Backblaze, permanently delete every file version beneath the disposable
`acceptance/restic` prefix. If the bucket contains nothing else, delete the
test bucket and revoke its application key. Only after confirming the exact
paths, remove the disposable local fixture, restores, and recovery export:

```bash
rm -rf -- "$COZY_TEST_ROOT" "$COZY_TEST_SECOND" \
  "$COZY_TEST_RESTORE" "$COZY_TEST_RECOVERY"
```

These are intentionally explicit destructive steps. Never substitute a home
directory, workspace root, production repository, shared bucket, or unresolved
variable.

## 15. Move to real data conservatively

For real use, create a new private bucket or new repository path and a new
restricted application key; do not reuse the destroyed acceptance repository.
Generate a new repository password, put the recovery fields in your password
manager, and verify that independent copy before removing the export.

Start with one small, noncritical source. Back it up, restore it to an alternate
root, compare it, and run `check --read-data`. Then add important sources
deliberately. Use the Balanced retention policy unless you have a reason to
choose otherwise, preview it, and confirm it once. Keep another independent
copy of irreplaceable data: one cloud repository is not a complete backup
strategy against account loss, credential loss, provider failure, or accidental
administrative deletion.

Repeat a sampled restore monthly and a full disaster-recovery drill at least
quarterly. A backup is trustworthy because restores continue to be tested, not
because an upload once reported success.
