# syntax=docker/dockerfile:1

FROM ghcr.io/tbxark/mcp-proxy:latest AS proxy
FROM ghcr.io/astral-sh/uv:latest AS uvbin
FROM node:22-bookworm-slim AS nodebin

FROM cyberillo/kali-mcp-server:slim

LABEL org.opencontainers.image.source="https://github.com/Amirwopi/altare-mcp-hub" \
      org.opencontainers.image.description="All-in-one rootless MCP Hub (Kali slim + Fetch + DuckDuckGo + Sequential Thinking + Memory + Time) behind Streamable HTTP mcp-proxy"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    UV_CACHE_DIR=/tmp/uv-cache \
    NPM_CONFIG_CACHE=/tmp/npm-cache \
    MCP_DATA_DIR=/data \
    PORT=8000 \
    PATH="/opt/mcp-venv/bin:/opt/venv/bin:/usr/local/bin:${PATH}"

# Runtime dependencies for Node + git-based uvx/npx MCP servers
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    libatomic1 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Copy static/pre-built binaries: mcp-proxy (Go), uv/uvx, and Node.js 22 LTS
COPY --from=proxy /main /usr/local/bin/mcp-proxy
COPY --from=uvbin /uv /uvx /usr/local/bin/
COPY --from=nodebin /usr/local/bin/node /usr/local/bin/node
COPY --from=nodebin /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
    ln -sf /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx && \
    ln -sf /usr/local/bin/node /usr/local/bin/nodejs && \
    chmod +x /usr/local/bin/mcp-proxy /usr/local/bin/uv /usr/local/bin/uvx

# Pre-install lightweight Python MCP servers into an isolated Python 3.12 venv (world-readable for rootless hosts)
RUN uv venv --python 3.12 /opt/mcp-venv && \
    uv pip install --python /opt/mcp-venv/bin/python --no-cache \
      mcp-server-fetch \
      duckduckgo-mcp-server \
      mcp-server-time && \
    chmod -R a+rX /opt/uv-python /opt/mcp-venv && \
    rm -rf /tmp/uv-cache

# Pre-install lightweight Node.js MCP servers globally
RUN npm install -g --no-audit --no-fund \
      @modelcontextprotocol/server-sequential-thinking \
      @modelcontextprotocol/server-memory && \
    rm -rf /tmp/npm-cache /root/.npm

# Copy default config and entrypoint helpers
RUN mkdir -p /etc/mcp-hub /data
COPY config.default.json /etc/mcp-hub/config.default.json
COPY render_config.py /usr/local/bin/render_config.py
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh /usr/local/bin/render_config.py /etc/mcp-hub/config.default.json && \
    chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/render_config.py && \
    chmod -R a+rX /etc/mcp-hub /opt/venv /usr/local/lib/node_modules && \
    chmod 0777 /data

# Build-time verification: confirm every binary exists and default config passes mcp-proxy validation
RUN for bin in mcp-proxy kali-mcp-server mcp-server-fetch duckduckgo-mcp-server mcp-server-time mcp-server-sequential-thinking mcp-server-memory uv uvx node npx; do \
      command -v "$bin" >/dev/null || { echo "MISSING BINARY: $bin"; exit 1; }; \
    done && \
    python3 /usr/local/bin/render_config.py /etc/mcp-hub/config.default.json /tmp/check.json && \
    mcp-proxy -config /tmp/check.json -check-config && \
    rm -f /tmp/check.json

EXPOSE 8000
WORKDIR /data

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD []
