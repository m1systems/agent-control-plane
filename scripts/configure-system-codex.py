#!/usr/bin/env python3
"""Converge ACP's managed Codex system defaults without replacing other TOML."""

import argparse
import json
import os
from pathlib import Path
import re
import stat
import tempfile
import tomllib

SOURCE = Path(__file__).resolve().parents[1] / "config/codex-system.toml"
DEFAULT_TARGET = Path("/etc/codex/config.toml")
KEY_NAME = re.compile(r"[A-Za-z0-9_-]+")
VALUE = r"""(?:"(?:\\.|[^"\\])*"|'[^']*'|[^ \t#\r\n]+)"""


def parse(text: str) -> dict:
    return tomllib.loads(text)


def scalar(value):
    if type(value) is str:
        return json.dumps(value, ensure_ascii=False)
    if type(value) is bool:
        return str(value).lower()
    if type(value) is int:
        return str(value)
    raise ValueError("Managed Codex defaults must be strings, booleans or integers")


def validate(wanted: dict) -> None:
    if not wanted:
        raise ValueError("Empty ACP Codex template")
    for key, value in wanted.items():
        if not KEY_NAME.fullmatch(key):
            raise ValueError(f"Unsupported managed key: {key}")
        scalar(value)
    port = wanted.get("mcp_oauth_callback_port")
    if type(port) is not int or not 1 <= port <= 65535:
        raise ValueError("Invalid MCP OAuth callback port")
    if wanted.get("sandbox_mode") not in ("read-only", "workspace-write", "danger-full-access"):
        raise ValueError("Invalid sandbox_mode")
    if wanted.get("approval_policy") not in ("untrusted", "on-request", "never", "on-failure"):
        raise ValueError("Invalid approval_policy")


def matches(actual, wanted):
    return type(actual) is type(wanted) and actual == wanted


def verify_values(config: dict, wanted: dict) -> None:
    for key, value in wanted.items():
        if not matches(config.get(key), value):
            raise ValueError(f"Managed Codex default differs: {key}")


def merge(original: str, wanted: dict) -> str:
    config = parse(original)
    expected = dict(config)
    expected.update(wanted)
    candidate = original
    for key, value in wanted.items():
        if matches(config.get(key), value):
            continue
        rendered = scalar(value)
        if key not in config:
            candidate = f"{key} = {rendered}\n" + candidate
            continue
        escaped = re.escape(key)
        pattern = re.compile(
            rf"""^(?P<before>[ \t]*(?:{escaped}|"{escaped}"|'{escaped}')[ \t]*=[ \t]*)"""
            rf"(?P<value>{VALUE})(?P<comment>[ \t]*(?:#.*)?)(?P<end>\r?\n?)$"
        )
        lines = candidate.splitlines(keepends=True)
        found = []
        for index, line in enumerate(lines):
            if line.lstrip().startswith("["):
                break
            match = pattern.fullmatch(line)
            if match:
                found.append((index, match))
        if len(found) != 1:
            raise ValueError(f"Cannot safely update top-level Codex key: {key}")
        index, match = found[0]
        lines[index] = f"{match['before']}{rendered}{match['comment']}{match['end']}"
        candidate = "".join(lines)
    result = parse(candidate)
    verify_values(result, wanted)
    if result != expected:
        raise ValueError("Generated Codex TOML changed unmanaged settings")
    return candidate


def check_access(path: Path) -> None:
    for item, mode in ((path.parent, stat.S_IXOTH), (path, stat.S_IROTH)):
        info = item.lstat()
        if stat.S_ISLNK(info.st_mode):
            raise ValueError(f"Refusing symbolic link: {item}")
        if info.st_uid != 0 or info.st_gid != 0:
            raise ValueError(f"Expected root:root ownership: {item}")
        if not (info.st_mode & mode):
            raise ValueError(f"Not accessible by all Codex users: {item}")
    if stat.S_IMODE(path.stat().st_mode) != 0o644:
        raise ValueError(f"Expected mode 0644 for {path}; refusing to expose existing private settings")


def apply(path: Path, wanted: dict, check: bool) -> None:
    if path.is_symlink() or path.parent.is_symlink():
        raise ValueError("Refusing symlinked Codex configuration path")
    if check:
        if not path.is_file():
            raise ValueError(f"Missing system Codex config: {path}")
        check_access(path)
        verify_values(parse(path.read_text(encoding="utf-8")), wanted)
        print(f"System Codex configuration OK: {path} ({', '.join(wanted)})")
        return

    if os.geteuid() != 0:
        raise PermissionError("Run system Codex provisioning as root")
    if path.parent.exists():
        if not path.parent.is_dir():
            raise ValueError(f"Not a directory: {path.parent}")
        folder = path.parent.lstat()
        if folder.st_uid != 0 or folder.st_gid != 0 or not folder.st_mode & stat.S_IXOTH:
            raise ValueError(f"Unsafe/inaccessible system Codex directory: {path.parent}")
    else:
        path.parent.mkdir(mode=0o755, parents=True)

    if path.exists():
        if not path.is_file():
            raise ValueError(f"Not a regular file: {path}")
        # Do not widen permissions on an existing file that may contain secrets.
        check_access(path)
        original = path.read_text(encoding="utf-8")
    else:
        original = ""
    updated = merge(original, wanted)
    if updated != original or not path.exists():
        temporary = None
        try:
            with tempfile.NamedTemporaryFile(
                mode="w", encoding="utf-8", dir=path.parent, delete=False
            ) as stream:
                temporary = Path(stream.name)
                stream.write(updated)
            temporary.chmod(0o644)
            os.replace(temporary, path)
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)
    check_access(path)
    print(f"System Codex configuration applied: {path} ({', '.join(wanted)})")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Only verify system state")
    parser.add_argument("--path", type=Path, default=DEFAULT_TARGET, help=argparse.SUPPRESS)
    args = parser.parse_args()
    wanted = parse(SOURCE.read_text(encoding="utf-8"))
    validate(wanted)
    apply(args.path, wanted, args.check)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, tomllib.TOMLDecodeError) as exc:
        raise SystemExit(f"ERROR: {exc}") from exc
