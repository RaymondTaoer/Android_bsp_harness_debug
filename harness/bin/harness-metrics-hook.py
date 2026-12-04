#!/usr/bin/env python3
"""PostToolUse hook: classify codegraph / ripgrep CLI usage for harness-metrics.

Reads the hook JSON from stdin, extracts a command string from any nested
"command" field, and appends a TSV event. Never writes to stdout; any error is
swallowed so the hook can never block the tool call.
"""

import json
import os
import platform
import re
import sys
import time

TREE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
METRICS_DIR = os.environ.get("HARNESS_METRICS_DIR") or os.path.join(
    TREE, "features", ".harness", ".state", "metrics"
)
EVENTS = os.path.join(METRICS_DIR, "events.tsv")
HEADER = "epoch\tiso\thost\tevent\tfeature\tresult\tpass\tfail\tskip\tvalue\tnote\n"

CODEGRAPH_RE = re.compile(
    r"\bcodegraph(?:\.exe)?\s+(?:query|explore|node|callers|callees|impact|files|context)\b"
)
CG_ROUTE_RE = re.compile(r"(?:^|[;&|]\s*)cg-route\b")
RG_RE = re.compile(r"(?:^|[;&|]\s*)(?:rg|ripgrep)(?:\.exe)?\b")
GREP_RECURSIVE_RE = re.compile(
    r"\bgrep(?:\.exe)?\s+(?:-[A-Za-z]*[rR][A-Za-z]*|--recursive)\b"
)


def find_command(obj):
    if isinstance(obj, dict):
        cmd = obj.get("command")
        if isinstance(cmd, str) and cmd.strip():
            return cmd
        for value in obj.values():
            found = find_command(value)
            if found:
                return found
    elif isinstance(obj, list):
        for value in obj:
            found = find_command(value)
            if found:
                return found
    return ""


def append(event, result, note=""):
    os.makedirs(METRICS_DIR, exist_ok=True)
    if not os.path.exists(EVENTS):
        with open(EVENTS, "w", encoding="utf-8") as fh:
            fh.write(HEADER)
    safe = str(note).replace("\t", " ").replace("\r", " ").replace("\n", " ")
    line = "\t".join([
        str(int(time.time())),
        time.strftime("%Y-%m-%dT%H:%M:%S%z"),
        platform.node() or "unknown",
        event,
        "",
        result,
        "",
        "",
        "",
        "1",
        safe,
    ])
    with open(EVENTS, "a", encoding="utf-8") as fh:
        fh.write(line + "\n")


def main():
    raw = sys.stdin.read()
    if not raw.strip():
        return 0
    try:
        data = json.loads(raw)
    except Exception:
        return 0
    # MCP codegraph calls (server uses the direct MCP server; Windows uses the
    # SMB adapter, which records its own event — avoid double counting there).
    tool = str(data.get("tool_name") or data.get("toolName") or "")
    if "codegraph" in tool.lower():
        if platform.system() == "Windows":
            return 0
        resp = data.get("tool_response") or {}
        err = False
        if isinstance(resp, dict):
            err = bool(resp.get("isError") or resp.get("is_error") or resp.get("error"))
        append("codegraph", "error" if err else "ok", "mcp")
        return 0

    cmd = find_command(data)
    if not cmd or "harness-metrics" in cmd:
        return 0
    # cg-route records its own hit/miss; do not double count.
    if CG_ROUTE_RE.search(cmd):
        return 0
    if CODEGRAPH_RE.search(cmd):
        append("codegraph", "ok", "cli")
    elif RG_RE.search(cmd) or GREP_RECURSIVE_RE.search(cmd):
        append("fallback", "ripgrep", "cli")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        sys.exit(0)
