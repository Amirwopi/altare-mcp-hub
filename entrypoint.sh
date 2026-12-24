#!/bin/sh
set -eu

DATA_DIR="${MCP_DATA_DIR:-/data}"
if ! mkdir -p "$DATA_DIR" 2>/dev/null || [ ! -w "$DATA_DIR" ]; then
    DATA_DIR="/tmp/mcp-data"
    mkdir -p "$DATA_DIR"
    export MCP_DATA_DIR="$DATA_DIR"
fi

# Ensure HOME is writable for rootless hosts so uvx/npx caches work cleanly
if [ -z "${HOME:-}" ] || [ ! -w "${HOME:-/nonexistent}" ]; then
    export HOME="/tmp/mcp-home"
    mkdir -p "$HOME"
fi

USER_CONFIG="${DATA_DIR}/config.json"
RUNTIME_CONFIG="/tmp/mcp-proxy-runtime.json"

if [ ! -f "$USER_CONFIG" ]; then
    echo "[mcp-hub] Initializing default config at ${USER_CONFIG}"
    cp /etc/mcp-hub/config.default.json "$USER_CONFIG"
fi

if [ -z "${MCP_AUTH_TOKEN:-}" ]; then
    echo "[mcp-hub] WARNING: MCP_AUTH_TOKEN is not set. Set MCP_AUTH_TOKEN in your host variables to require Bearer auth."
fi

python3 /usr/local/bin/render_config.py "$USER_CONFIG" "$RUNTIME_CONFIG"
mcp-proxy -config "$RUNTIME_CONFIG" -check-config

PORT_DISPLAY="${PORT:-8000}"
echo "[mcp-hub] Starting Streamable-HTTP MCP Hub on :${PORT_DISPLAY}"
echo "[mcp-hub] Endpoints: /<server>/mcp (default: /kali/mcp, /fetch/mcp, /duckduckgo/mcp, /sequential-thinking/mcp, /memory/mcp, /time/mcp)"
echo "[mcp-hub] Health: /_healthz | Readiness: /_readyz"

exec mcp-proxy -config "$RUNTIME_CONFIG" "$@"
