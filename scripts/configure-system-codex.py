#!/usr/bin/env python3
"""Converge ACP's single managed Codex system default without replacing other TOML."""

import argparse
import os
from pathlib import Path
import re
import stat
import tempfile
import tomllib

SOURCE = Path(__file__).resolve().parents[1] / "config/codex-system.toml"
DEFAULT_TARGET = Path("/etc/codex/config.toml")
KEY = "mcp_oauth_callback_port"
KEY_LINE = re.compile(
    r'^(?P<before>[ \t]*(?:mcp_oauth_callback_port|"mcp_oauth_callback_port"|'
    r"'mcp_oauth_callback_port')[ \t]*=[ \t]*)(?P<value>[^\s#\r\n]+)"
    r"(?P<comment>[ \t]*(?:#.*)?)(?P<end>\r?\n?)$"
)


def parse(text: str) -> dict:
    return tomllib.loads(text)


def merge(original: str, port: int) -> str:
    config = parse(original)
    if config.get(KEY) == port:
        return original
    if KEY not in config:
        candidate = f"{KEY} = {port}\n" + original
    else:
        lines = original.splitlines(keepends=True)
        found = False
        in_table = False
        for index, line in enumerate(lines):
            # Top-level keys can only appear before the first TOML table.
            if line.lstrip().startswith("["):
                in_table = True
            if in_table:
                continue
            match = KEY_LINE.fullmatch(line)
            if match:
                if found:
                    raise ValueError("Ambiguous duplicate Codex callback port")
                lines[index] = (
                    f"{match['before']}{port}{match['comment']}{match['end']}"
                )
                found = True
        if not found:
            raise ValueError("Existing top-level callback port cannot be updated safely")
        candidate = "".join(lines)
    if parse(candidate).get(KEY) != port:
        raise ValueError("Generated Codex TOML did not retain the requested port")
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


def apply(path: Path, port: int, check: bool) -> None:
    if path.is_symlink() or path.parent.is_symlink():
        raise ValueError("Refusing symlinked Codex configuration path")
    if check:
        if not path.is_file():
            raise ValueError(f"Missing system Codex config: {path}")
        check_access(path)
        actual = parse(path.read_text(encoding="utf-8")).get(KEY)
        if actual != port or type(actual) is not int:
            raise ValueError(f"Expected {KEY} = {port}, got {actual!r}")
        print(f"System Codex configuration OK: {path} ({KEY} = {port})")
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
    updated = merge(original, port)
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
    print(f"System Codex configuration applied: {path} ({KEY} = {port})")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Only verify system state")
    parser.add_argument("--path", type=Path, default=DEFAULT_TARGET, help=argparse.SUPPRESS)
    args = parser.parse_args()
    wanted = parse(SOURCE.read_text(encoding="utf-8"))
    if set(wanted) != {KEY} or type(wanted[KEY]) is not int or not (1 <= wanted[KEY] <= 65535):
        raise ValueError("ACP Codex template must contain exactly one valid callback port")
    apply(args.path, wanted[KEY], args.check)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, tomllib.TOMLDecodeError) as exc:
        raise SystemExit(f"ERROR: {exc}") from exc
