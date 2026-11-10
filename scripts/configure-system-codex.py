#!/usr/bin/env python3
"""Converge ACP's single managed Codex system default without replacing other TOML."""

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



MCP_SERVER_NAME = "res-mcp-eval"
MCP_SERVER_TABLE = f"mcp_servers.{MCP_SERVER_NAME}"


def managed_server() -> dict:
    wanted = parse(SOURCE.read_text(encoding="utf-8"))
    if set(wanted) != {KEY, "mcp_servers"}:
        raise ValueError("ACP Codex template may manage only callback port and MCP servers")
    if type(wanted[KEY]) is not int or not (1 <= wanted[KEY] <= 65535):
        raise ValueError("Invalid ACP Codex callback port")
    servers = wanted["mcp_servers"]
    if set(servers) != {MCP_SERVER_NAME}:
        raise ValueError("Unexpected managed Codex MCP server")
    server = servers[MCP_SERVER_NAME]
    if set(server) != {"url", "oauth_resource", "scopes", "oauth"}:
        raise ValueError("Unexpected managed Codex MCP server keys")
    if set(server["oauth"]) != {"client_id", "callback_url"}:
        raise ValueError("Unexpected managed Codex MCP OAuth keys")
    for key in ("url", "oauth_resource"):
        if not isinstance(server[key], str) or not server[key]:
            raise ValueError(f"Invalid managed MCP field: {key}")
    if not isinstance(server["scopes"], list) or not server["scopes"] or not all(
        isinstance(v, str) and v for v in server["scopes"]
    ):
        raise ValueError("Invalid managed MCP scopes")
    for key in ("client_id", "callback_url"):
        if not isinstance(server["oauth"][key], str) or not server["oauth"][key]:
            raise ValueError(f"Invalid managed OAuth field: {key}")
    return server


def _toml_value(value):
    if isinstance(value, str):
        return json.dumps(value)
    if isinstance(value, list) and all(isinstance(v, str) for v in value):
        return "[" + ", ".join(json.dumps(v) for v in value) + "]"
    raise ValueError("Unsupported managed Codex value type")


def _table_heading(line):
    match = re.fullmatch(r"\s*\[([^\]\r\n]+)\][ \t]*(?:#.*)?", line.strip())
    return match.group(1).strip() if match else None


def _merge_table(text, table, managed):
    lines = text.splitlines(keepends=True)
    sections = [(i, _table_heading(line)) for i, line in enumerate(lines)]
    starts = [i for i, name in sections if name == table]
    if len(starts) != 1:
        raise ValueError(f"Cannot safely update missing or nonstandard [{table}] table")
    start = starts[0] + 1
    end = next((i for i, name in sections if i >= start and name is not None), len(lines))
    for i in range(start, end):
        if lines[i].lstrip().startswith("[["):
            end = i
            break
    for key, wanted in managed.items():
        pattern = re.compile(
            r"^(?P<prefix>[ \t]*(?:" + re.escape(key) + r'|"'
            + re.escape(key) + r'"|\'' + re.escape(key)
            + r"')[ \t]*=[ \t]*)(?P<rest>.*)$"
        )
        matches = [
            (i, result)
            for i in range(start, end)
            if (result := pattern.fullmatch(lines[i].rstrip("\r\n"))) is not None
        ]
        if len(matches) > 1:
            raise ValueError(f"Duplicate {key} in [{table}]")
        literal = _toml_value(wanted)
        if matches:
            i, match = matches[0]
            rest = match["rest"]
            # Do not mistake '#' within a quoted value for a TOML comment.
            quote = None
            escaped = False
            comment = None
            for j, char in enumerate(rest):
                if escaped:
                    escaped = False
                elif quote == '"' and char == "\\":
                    escaped = True
                elif quote is not None:
                    if char == quote:
                        quote = None
                elif char in ("'", '"'):
                    quote = char
                elif char == "#":
                    comment = j
                    break
            before = rest[:comment] if comment is not None else rest
            try:
                tomllib.loads("v = " + before)
            except tomllib.TOMLDecodeError as exc:
                raise ValueError(f"Cannot safely rewrite multiline {key} in [{table}]") from exc
            trailing = rest[comment:] if comment is not None else ""
            spacing = " " if comment is not None and before.endswith((" ", "\t")) else ""
            endline = "\r\n" if lines[i].endswith("\r\n") else "\n" if lines[i].endswith("\n") else ""
            lines[i] = match["prefix"] + literal + spacing + trailing + endline
        else:
            lines.insert(end, f"{key} = {literal}\n")
            end += 1
    return "".join(lines)


def verify_mcp(config: dict, desired: dict) -> None:
    server = config.get("mcp_servers", {}).get(MCP_SERVER_NAME, {})
    for key in ("url", "oauth_resource", "scopes"):
        if server.get(key) != desired[key]:
            raise ValueError(f"Expected {MCP_SERVER_NAME}.{key} = {desired[key]!r}")
    for key in ("client_id", "callback_url"):
        if server.get("oauth", {}).get(key) != desired["oauth"][key]:
            raise ValueError(f"Expected {MCP_SERVER_NAME}.oauth.{key} = {desired['oauth'][key]!r}")


def merge_mcp(original: str, desired: dict) -> str:
    current = parse(original).get("mcp_servers", {})
    if not isinstance(current, dict):
        raise ValueError("Unsupported mcp_servers representation")
    managed = current.get(MCP_SERVER_NAME)
    parent = {key: desired[key] for key in ("url", "oauth_resource", "scopes")}
    oauth = {key: desired["oauth"][key] for key in ("client_id", "callback_url")}
    if managed is None:
        result = original + ("" if not original or original.endswith("\n") else "\n")
        result += ("\n" if original else "") + f"[{MCP_SERVER_TABLE}]\n"
        result += "".join(f"{k} = {_toml_value(v)}\n" for k, v in parent.items())
        result += f"\n[{MCP_SERVER_TABLE}.oauth]\n"
        result += "".join(f"{k} = {_toml_value(v)}\n" for k, v in oauth.items())
    else:
        if not isinstance(managed, dict):
            raise ValueError("Existing managed MCP server must be a TOML table")
        result = _merge_table(original, MCP_SERVER_TABLE, parent)
        if managed.get("oauth") is None:
            result += ("" if result.endswith("\n") else "\n") + f"\n[{MCP_SERVER_TABLE}.oauth]\n"
            result += "".join(f"{k} = {_toml_value(v)}\n" for k, v in oauth.items())
        else:
            result = _merge_table(result, MCP_SERVER_TABLE + ".oauth", oauth)
    verify_mcp(parse(result), desired)
    return result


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
    desired = managed_server()
    if path.is_symlink() or path.parent.is_symlink():
        raise ValueError("Refusing symlinked Codex configuration path")
    if check:
        if not path.is_file():
            raise ValueError(f"Missing system Codex config: {path}")
        check_access(path)
        current = parse(path.read_text(encoding="utf-8"))
        actual = current.get(KEY)
        if actual != port or type(actual) is not int:
            raise ValueError(f"Expected {KEY} = {port}, got {actual!r}")
        verify_mcp(current, desired)
        print(f"System Codex configuration OK: {path} ({KEY} = {port}, MCP {MCP_SERVER_NAME})")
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
    updated = merge_mcp(merge(original, port), desired)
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
    print(f"System Codex configuration applied: {path} ({KEY} = {port}, MCP {MCP_SERVER_NAME})")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Only verify system state")
    parser.add_argument("--path", type=Path, default=DEFAULT_TARGET, help=argparse.SUPPRESS)
    args = parser.parse_args()
    wanted = parse(SOURCE.read_text(encoding="utf-8"))
    managed_server()  # Validate managed fields; no credentials/secrets accepted.
    apply(args.path, wanted[KEY], args.check)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, tomllib.TOMLDecodeError) as exc:
        raise SystemExit(f"ERROR: {exc}") from exc
