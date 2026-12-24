#!/usr/bin/env python3
"""Render runtime mcp-proxy config from /data/config.json + environment variables."""

import json
import os
import sys


def main() -> int:
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <input_config.json> <output_config.json>", file=sys.stderr)
        return 2

    in_path, out_path = sys.argv[1], sys.argv[2]
    with open(in_path, "r", encoding="utf-8") as f:
        cfg = json.load(f)

    port = os.environ.get("PORT", "8000").strip() or "8000"
    base_url = os.environ.get("MCP_BASE_URL", "").strip() or f"http://0.0.0.0:{port}"

    proxy = cfg.setdefault("mcpProxy", {})
    proxy["addr"] = f":{port}"
    proxy["baseURL"] = base_url.rstrip("/")
    proxy.setdefault("type", "streamable-http")

    opts = proxy.setdefault("options", {})
    raw_tokens = os.environ.get("MCP_AUTH_TOKEN", "").strip()
    if raw_tokens:
        tokens = [t.strip() for t in raw_tokens.split(",") if t.strip()]
        if tokens:
            opts["authTokens"] = tokens
    else:
        # Remove any empty authTokens list so -check-config stays valid
        if "authTokens" in opts and not opts["authTokens"]:
            del opts["authTokens"]

    # Forward KALI_MCP_ALLOWED_TARGETS into the kali server block if present
    allowed_targets = os.environ.get("KALI_MCP_ALLOWED_TARGETS", "").strip()
    servers = cfg.setdefault("mcpServers", {})
    if allowed_targets and "kali" in servers and isinstance(servers["kali"], dict):
        kali_env = servers["kali"].setdefault("env", {})
        kali_env.setdefault("KALI_MCP_ALLOWED_TARGETS", allowed_targets)

    # Ensure memory file points to a writable directory
    data_dir = os.environ.get("MCP_DATA_DIR", "/data").strip() or "/data"
    if "memory" in servers and isinstance(servers["memory"], dict):
        mem_env = servers["memory"].setdefault("env", {})
        mem_env.setdefault("MEMORY_FILE_PATH", os.path.join(data_dir, "memory.jsonl"))

    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
