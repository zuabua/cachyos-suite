# Cozy Protect CLI handbook

This is the complete terminal guide for creating, operating, recovering, and
removing an encrypted Cozy Protect repository on Backblaze B2. `cozy protect`
backs up personal files; `cozy backup` is a different command that protects
Cozy's own configuration during upgrades.

Before using real data, complete the disposable end-to-end acceptance test in
[BACKUP_TRUST_TEST.md](BACKUP_TRUST_TEST.md).

## What the names mean

- **Bucket:** the Backblaze container, for example `desktop-backups`.
- **Repository path:** a virtual folder inside the bucket, normally
  `cozy/restic`. One bucket can contain multiple independent repositories.
- **Repository password:** the irreplaceable Restic encryption password. It is
  unrelated to the Backblaze account password or application key.
- **Application key:** a revocable Backblaze credential granting access to the
  bucket.
- **Recovery record:** a private JSON export containing the endpoint, bucket,
  repository path, application key, and repository password.
- **Source:** an existing file or folder beneath the current `$HOME`, selected
  explicitly for future backups.
- **Snapshot:** the state of all available selected sources at one backup time.

The recovery record is sufficient to reconnect while its Backblaze application
key remains valid. The repository password must also be copied into a password
manager: losing it makes the encrypted repository unrecoverable. Do not keep
the only recovery record inside a folder whose only copy is in that repository.

## Prepare Backblaze B2

Create or choose a private bucket. Default server-side encryption with SSE-B2
may be enabled; Restic still encrypts data locally before upload. Leave Object
Lock disabled unless a deliberate immutable-retention policy is required,
because it can prevent pruning or deletion.

Create a read/write application key restricted to the chosen bucket. It must be
able to list and read the bucket and create, read, and delete files. Copy both
the application-key ID and secret application key when Backblaze displays them.

The endpoint is the bucket's S3 endpoint in Backblaze, in this form:

```text
https://s3.eu-central-003.backblazeb2.com
```

Use the endpoint shown for the bucket's region, not the Backblaze website URL.
The repository path is your choice. `cozy/restic` is a sensible default and
does not need to exist beforehand.

Verify the local prerequisites:

```bash
cozy doctor
cozy protect status
```

Restic, `secret-tool`, and an unlocked Secret Service provider such as GNOME
Keyring must be available in the desktop session.

## Create a new repository

This initializes a new Restic repository inside an existing B2 bucket:

```bash
mkdir -p "$HOME/.local/share/cozy-recovery"
chmod 700 "$HOME/.local/share/cozy-recovery"
cozy protect setup --interactive \
  --recovery-file "$HOME/.local/share/cozy-recovery/cozy-recovery.json"
```

Enter the B2 endpoint, existing bucket, repository path, application-key ID,
and secret application key. Leave the repository-password prompt empty to have
Cozy generate a strong password. The destination directory must already exist.
Cozy creates a new `0600` recovery file and refuses to overwrite one.

If the chosen bucket/path already contains a repository, setup stops. Connect
to it with its original repository password, or run setup again with a new path
such as `cozy/laptop-2`. A new repository path in an existing bucket is still a
**new repository**; it is not a connection to the old one.

Immediately copy every field from the recovery record into a password manager.
After verifying that copy, remove the exported file if desired. Cozy's normal
state file contains no secrets; working credentials are stored in the desktop
keyring.

Fresh setup intentionally selects no folders and creates none.

## Connect an existing repository

On a fresh Cozy install, the simplest recovery path is:

```bash
cozy protect connect --recovery-file /path/to/cozy-recovery.json
```

The file must be a regular, private file owned by the current user. If its
fields are stored only in a password manager, enter them instead:

```bash
cozy protect connect --interactive
```

This opens and validates the existing repository; it never initializes a new
one. Sources are intentionally not imported from another machine's local
configuration, so select the folders that should be backed up from this
installation after connecting.

If another repository is already configured locally, disconnect it first:

```bash
cozy protect reset --confirm
```

That reset removes only local Cozy state and keyring entries. It does not alter
B2 and does not delete recovery files.

## Select and back up files

Only existing paths below `$HOME` can be selected. Parent and child selections
cannot overlap:

```bash
cozy protect source list
cozy protect source add "$HOME/Documents"
cozy protect source add "$HOME/Pictures/Family"
cozy protect source remove Documents
cozy protect run
```

`source remove` accepts the stored home-relative name, which is useful if the
original folder no longer exists. Removing a source affects future snapshots;
it does not erase that data from old snapshots.

If a selected source disappears, Cozy marks it unavailable and backs up other
available selections. It never recreates the folder. A run is refused when no
sources are selected or every selected source is unavailable.

Inspect the result and repository health:

```bash
cozy protect status
cozy protect snapshots
cozy protect check
cozy protect check --read-data
```

`check` verifies repository structure. `--read-data` downloads and validates
stored pack data and may transfer a substantial amount.

## Schedule and observe backups

Automatic backups run only while the Cozy desktop session is active. Choose one
frequency or return to manual-only operation:

```bash
cozy protect schedule status
cozy protect schedule set hourly
cozy protect schedule set daily
cozy protect schedule set weekly
cozy protect schedule set off
```

Enabling a schedule starts its first interval from that moment; it does not
immediately upload unexpectedly. If the computer is asleep, offline, or logged
out when a run becomes due, the session watcher catches up after the desktop
returns. A failed or overlapping attempt waits 15 minutes before retrying.
Only one backup, restore, check, or cleanup can mutate the repository at once.

Inspect aggregate operation progress from another terminal:

```bash
cozy protect progress
```

The progress record contains only the operation phase, aggregate file/byte
counts, percentage, timing, and outcome. It never stores current filenames,
source paths, repository details, or credentials. If an operation is killed or
the machine loses power, the next progress read recognizes the abandoned lock
and marks the operation failed rather than showing it as permanently running.

Scheduled success notifications are quiet. Failures and unavailable-source
warnings direct you to Backup Settings without including paths or destination
details. `cozy protect daemon` is started by the desktop session; it is not
normally launched by hand.

## Retain useful history without unbounded growth

The default saved policy keeps up to 24 hourly, 7 daily, 5 weekly, 12 monthly,
and 3 yearly snapshots. These periods overlap—a single snapshot can satisfy
several rules—so the actual retained total is normally lower than their sum.
Retention starts disabled and never deletes anything merely because a schedule
was enabled.

Inspect or change the saved counts:

```bash
cozy protect retention status
cozy protect retention set \
  --keep-hourly 24 --keep-daily 7 --keep-weekly 5 \
  --keep-monthly 12 --keep-yearly 3
```

Every policy edit disables automatic cleanup and requires a fresh review. Ask
Restic for the exact dry-run result:

```bash
cozy protect retention preview
```

The output contains sanitized `keep` and `remove` lists, the exact repository
identity, and a `previewToken`. Copy the identity and token into the confirmed
apply command:

```bash
cozy protect retention apply \
  --confirm "your-existing-bucket/cozy/restic" \
  --preview-token "paste-the-64-character-preview-token"
```

If the policy or snapshots changed since preview, Cozy refuses the operation
and requires another preview. A matching apply forgets only expired snapshots
tagged `cozy-protect`; when anything expires, it prunes chunks no retained
snapshot references and verifies the repository. It then enables the approved
policy after future successful scheduled backups. A backup remains recorded as
successful if its subsequent cleanup fails, while a separate attention
notification reports cleanup trouble.

Disable future automatic cleanup without changing the saved counts:

```bash
cozy protect retention disable
```

Restic cannot predict exact reclaimed bytes before pruning because snapshots
share deduplicated chunks. The preview therefore reports exact snapshot actions,
not a misleading storage estimate.

## Inspect and restore

List snapshots, then use one complete or unambiguous snapshot ID:

```bash
cozy protect snapshots
cozy protect files SNAPSHOT_ID
```

Restore every root represented by a snapshot to its original home-relative
locations:

```bash
cozy protect restore SNAPSHOT_ID --to-home --all
```

Or place the complete snapshot beneath an existing review root:

```bash
mkdir -p "$HOME/recovery-review"
cozy protect restore SNAPSHOT_ID \
  --target-root "$HOME/recovery-review" --all
```

If that snapshot contains `Documents`, `Pictures`, and another selected root,
all three are recreated beneath the chosen destination. Full restore uses the
same fail/skip/replace collision policy and confirmation boundary as selective
restore.

During either full or selective restore, `cozy protect progress` and the restore
review bar expose two aggregate phases. **Downloading snapshot** streams Restic's
file/byte totals into a private mode-`0700` staging area on the selected
destination filesystem. Before downloading, Cozy checks for enough free space
to hold both the staged and placed copies plus a small reserve. **Placing
restored files** then tracks the private staged copy into the chosen
destination, including chunk-level byte progress for a single large file.
Filenames are discarded.

Restore only a subfolder to its original home-relative position:

```bash
cozy protect restore SNAPSHOT_ID --to-home \
  --include Documents/Testfolder
```

That places the selection at `$HOME/Documents/Testfolder`, even if the snapshot
was created under a different username. Restore beneath another existing root:

```bash
cozy protect restore SNAPSHOT_ID --target-root "$HOME/recovery-review" \
  --include Documents/Testfolder
```

The result is `$HOME/recovery-review/Documents/Testfolder`. Repeat `--include`
to select unrelated files or folders without restoring their siblings:

```bash
cozy protect restore SNAPSHOT_ID --target-root "$HOME/recovery-review" \
  --include Documents/Testfolder \
  --include Pictures/Family/photo.jpg
```

Existing destination content fails safely by default. `--conflict skip` keeps
collisions and restores everything else. `--conflict replace` replaces only
colliding paths and should be used after reviewing the target. Unrelated files
are never deleted.

For a review restore, compare before copying anything onward:

```bash
diff -r -- "$HOME/Documents" "$HOME/recovery-review/Documents"
```

## Recover after common failures

### Repository initialized but keyring storage failed

Setup writes the recovery record before initialization. If B2 initialization
succeeded but keyring storage failed, fix or unlock Secret Service, locally
reset if Cozy shows configured, and reconnect:

```bash
cozy protect reset --confirm
cozy protect connect --recovery-file /path/to/cozy-recovery.json
```

Do not run setup again at the same path.

### Backblaze application key was revoked or rotated

The repository password remains unchanged. Create a replacement B2 key with
access to the same bucket, locally reset, and use `connect --interactive` with
the original endpoint, bucket, repository path, and repository password plus
the new B2 credentials. Update the password-manager record. An old recovery
file still contains the revoked application key, so it cannot reconnect by
itself.

### Cozy was reinstalled or the local profile was lost

Install the prerequisites, ensure the keyring is available, then use
`connect --recovery-file` or `connect --interactive`. Re-add desired local
sources. Existing snapshots remain browsable even with zero sources selected.

### Repository password was lost

There is no password reset or bypass for Restic encryption. Recover it from the
password manager or recovery record. Otherwise choose a new repository path and
start a new repository; delete the inaccessible repository only when certain no
remaining copy of the password exists.

### A backup or check was interrupted

Run `cozy protect check`. Restic repositories are designed to tolerate an
interrupted backup. Retry the backup after a healthy check. If clearing was
interrupted after snapshots were removed, repeat the confirmed clear command;
it still retries prune and verification when zero snapshots remain.

## Clear, disconnect, or permanently erase

These operations are intentionally separate.

### Stop backing up one source

```bash
cozy protect source remove Documents/Testfolder
```

Old snapshots still contain it.

### Disconnect this computer only

```bash
cozy protect reset --confirm
```

B2 objects and recovery records are preserved. This is the correct operation
before reconnecting with changed credentials.

### Clear all Cozy snapshots but retain the repository

Preview the exact repository and snapshots first:

```bash
cozy protect clear plan
```

Apply requires the exact `bucket/repository-path` printed by the plan:

```bash
cozy protect clear apply \
  --confirm "your-existing-bucket/cozy/restic"
```

This removes snapshots tagged `cozy-protect`, prunes unreferenced Restic data,
and runs a repository check. It may take a long time and requires B2 delete
permission. Do not interrupt it intentionally. The repository configuration and
encryption keys remain, so it can accept future backups. Snapshots in the same
repository without the `cozy-protect` tag are not removed.

Restic documents this forget/prune distinction in its
[snapshot removal guide](https://restic.readthedocs.io/en/latest/060_forget.html).

### Permanently erase the remote repository

First run the clear operation above and verify that `cozy protect snapshots`
returns an empty list. Then, in Backblaze **Browse Files**, delete the complete
repository prefix, for example `cozy/restic`. B2 folders are virtual prefixes,
so deleting only visible current files may not remove older file versions.
Ensure every version beneath that prefix is permanently deleted. Backblaze's
[file-management guide](https://www.backblaze.com/docs/cloud-storage-upload-and-manage-files)
and [file-version guide](https://www.backblaze.com/docs/cloud-storage-file-versions)
describe that distinction.

If the bucket was dedicated to this test, empty all files and versions and then
delete the bucket in Bucket Settings. Backblaze requires a bucket to be empty
before deletion; see its
[bucket-management guide](https://www.backblaze.com/docs/cloud-storage-create-and-manage-buckets).
Do not delete a shared bucket merely to remove one repository prefix.

Finally disconnect locally and, only after checking their exact paths, remove
the exported recovery record and any temporary restore-review directory. Revoking
the test application key in Backblaze closes the remaining credential.

## Current boundaries

The CLI does not rotate the Restic repository password, delete arbitrary
non-Cozy snapshots, or permanently erase a B2 prefix/bucket. Those destructive
administrative operations stay explicit. Policy cleanup only covers snapshots
tagged `cozy-protect`; permanent Backblaze deletion remains a provider-side
operation.
