"""Secure, atomic JSON persistence shared by Cozy command-line helpers."""

from __future__ import annotations

import copy
import fcntl
import json
import os
import tempfile
from contextlib import contextmanager
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Callable, Iterator


JsonValue = Any
Migration = Callable[[JsonValue], JsonValue]
Normalizer = Callable[[JsonValue], JsonValue]


class StateError(RuntimeError):
    """A persistence failure that never includes stored content."""

    def __init__(self, path: Path, operation: str, reason: object) -> None:
        self.path = path
        self.operation = operation
        self.reason = str(reason)
        super().__init__(f"Could not {operation} {path}: {self.reason}")


def _copy_default(default: JsonValue | Callable[[], JsonValue]) -> JsonValue:
    value = default() if callable(default) else default
    return copy.deepcopy(value)


def ensure_directory(path: Path, mode: int = 0o700) -> None:
    try:
        path.mkdir(parents=True, exist_ok=True)
        os.chmod(path, mode)
    except OSError as error:
        raise StateError(path, "prepare state directory", error) from error


def _sync_directory(path: Path) -> None:
    descriptor = -1
    try:
        descriptor = os.open(path, os.O_RDONLY | getattr(os, "O_DIRECTORY", 0))
        os.fsync(descriptor)
    except OSError as error:
        raise StateError(path, "sync state directory", error) from error
    finally:
        if descriptor >= 0:
            os.close(descriptor)


def atomic_write_text(
    path: Path,
    content: str,
    *,
    file_mode: int = 0o600,
    directory_mode: int = 0o700,
) -> None:
    ensure_directory(path.parent, directory_mode)
    descriptor = -1
    temporary: Path | None = None
    try:
        descriptor, temporary_name = tempfile.mkstemp(
            prefix=f".{path.name}.", dir=path.parent
        )
        temporary = Path(temporary_name)
        os.fchmod(descriptor, file_mode)
        with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
            descriptor = -1
            handle.write(content)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
        temporary = None
        os.chmod(path, file_mode)
        _sync_directory(path.parent)
    except (OSError, TypeError, ValueError) as error:
        raise StateError(path, "write state file", error) from error
    finally:
        if descriptor >= 0:
            os.close(descriptor)
        if temporary is not None:
            try:
                temporary.unlink(missing_ok=True)
            except OSError:
                pass


def atomic_write_json(
    path: Path,
    value: JsonValue,
    *,
    pretty: bool = False,
    sort_keys: bool = False,
    ensure_ascii: bool = False,
    file_mode: int = 0o600,
    directory_mode: int = 0o700,
) -> None:
    try:
        if pretty:
            content = json.dumps(
                value, ensure_ascii=ensure_ascii, indent=2, sort_keys=sort_keys
            ) + "\n"
        else:
            content = json.dumps(
                value, ensure_ascii=ensure_ascii, separators=(",", ":"),
                sort_keys=sort_keys,
            ) + "\n"
    except (TypeError, ValueError) as error:
        raise StateError(path, "serialize state file", error) from error
    atomic_write_text(
        path, content, file_mode=file_mode, directory_mode=directory_mode
    )


def read_json(
    path: Path,
    default: JsonValue | Callable[[], JsonValue],
    *,
    expected_type: type | tuple[type, ...] | None = None,
    strict: bool = False,
) -> JsonValue:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return _copy_default(default)
    except (OSError, json.JSONDecodeError) as error:
        if strict:
            raise StateError(path, "read state file", error) from error
        return _copy_default(default)
    if expected_type is not None and not isinstance(value, expected_type):
        if strict:
            raise StateError(path, "read state file", "unexpected JSON type")
        return _copy_default(default)
    return value


@dataclass
class JsonStore:
    path: Path
    default: JsonValue | Callable[[], JsonValue]
    expected_type: type | tuple[type, ...] | None = dict
    strict: bool = False
    current_version: int | None = None
    migrations: dict[int, Migration] = field(default_factory=dict)
    normalizer: Normalizer | None = None
    file_mode: int = 0o600
    directory_mode: int = 0o700
    pretty: bool = False
    sort_keys: bool = False

    @property
    def lock_path(self) -> Path:
        return self.path.with_suffix(self.path.suffix + ".lock")

    def _prepare(self, value: JsonValue) -> JsonValue:
        prepared = copy.deepcopy(value)
        if self.current_version is not None:
            if not isinstance(prepared, dict):
                raise StateError(self.path, "migrate state file", "versioned state is not an object")
            raw_version = prepared.get("version", 0)
            if not isinstance(raw_version, int) or isinstance(raw_version, bool):
                raise StateError(self.path, "migrate state file", "invalid schema version")
            if raw_version > self.current_version:
                raise StateError(self.path, "migrate state file", "schema is newer than this Cozy version")
            while raw_version < self.current_version:
                migration = self.migrations.get(raw_version)
                if migration is None:
                    raise StateError(self.path, "migrate state file", f"missing migration from version {raw_version}")
                prepared = migration(copy.deepcopy(prepared))
                if not isinstance(prepared, dict):
                    raise StateError(self.path, "migrate state file", "migration returned non-object state")
                next_version = prepared.get("version")
                if next_version != raw_version + 1:
                    raise StateError(self.path, "migrate state file", "migration did not advance one version")
                raw_version = next_version
        if self.normalizer is not None:
            prepared = self.normalizer(prepared)
        if self.expected_type is not None and not isinstance(prepared, self.expected_type):
            raise StateError(self.path, "normalize state file", "unexpected JSON type")
        return prepared

    def read(self) -> JsonValue:
        value = read_json(
            self.path, self.default,
            expected_type=self.expected_type,
            strict=self.strict,
        )
        try:
            return self._prepare(value)
        except StateError:
            if self.strict:
                raise
            return self._prepare(_copy_default(self.default))

    @contextmanager
    def locked(self) -> Iterator[None]:
        ensure_directory(self.path.parent, self.directory_mode)
        descriptor = -1
        try:
            descriptor = os.open(self.lock_path, os.O_CREAT | os.O_RDWR, self.file_mode)
            os.fchmod(descriptor, self.file_mode)
            fcntl.flock(descriptor, fcntl.LOCK_EX)
            yield
        except OSError as error:
            raise StateError(self.lock_path, "lock state file", error) from error
        finally:
            if descriptor >= 0:
                try:
                    fcntl.flock(descriptor, fcntl.LOCK_UN)
                finally:
                    os.close(descriptor)

    def _write_unlocked(self, value: JsonValue) -> None:
        prepared = self._prepare(value)
        atomic_write_json(
            self.path,
            prepared,
            pretty=self.pretty,
            sort_keys=self.sort_keys,
            file_mode=self.file_mode,
            directory_mode=self.directory_mode,
        )

    def write(self, value: JsonValue) -> JsonValue:
        with self.locked():
            self._write_unlocked(value)
        return value

    def update(self, mutate: Callable[[JsonValue], JsonValue | None]) -> JsonValue:
        with self.locked():
            value = self.read()
            result = mutate(value)
            updated = value if result is None else result
            self._write_unlocked(updated)
            return copy.deepcopy(updated)
