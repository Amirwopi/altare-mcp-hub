# Altare MCP Hub

All-in-one, rootless-friendly Docker image that runs multiple **Model Context Protocol (MCP)** servers inside a **single container** behind [`tbxark/mcp-proxy`](https://github.com/TBXark/mcp-proxy) over **Streamable HTTP** on a single port, with optional Bearer token authentication.

Built for single-container cloud hosts (such as Altare) where Docker-in-Docker is not available.

## Included Pre-Installed MCP Servers

All routes are served over Streamable HTTP at `http://<host>:<port>/<server>/mcp`:

| Route | Server | Description |
|---|---|---|
| `/kali/mcp` | `cyberillo/kali-mcp-server:slim` | Authorized network/web security tools (`nmap`, `whois`, `dnsenum`, `whatweb`, `nikto`, `gobuster`, `dirb`, `ffuf`, `wfuzz`, `smbclient`, `sqlmap`) |
| `/fetch/mcp` | `mcp-server-fetch` | Fetch web pages / APIs as clean Markdown |
| `/duckduckgo/mcp` | `duckduckgo-mcp-server` | Web search without an API key |
| `/sequential-thinking/mcp` | `@modelcontextprotocol/server-sequential-thinking` | Structured step-by-step reasoning |
| `/memory/mcp` | `@modelcontextprotocol/server-memory` | Persistent knowledge graph stored at `/data/memory.jsonl` |
| `/time/mcp` | `mcp-server-time` | Time and timezone conversions |

`uv`/`uvx` and `node`/`npx` are also pre-installed, so you can add more MCP servers at runtime by editing `/data/config.json` without rebuilding the image.

## Deploy on Altare

- **Image:** `ghcr.io/amirwopi/altare-mcp-hub:latest`
- **Port:** `8000`
- **Data folder:** `/data`
- **Start command:** *(leave empty)*
- **Disk:** at least `2048 MiB` (`2 GB`)
- **Variables (recommended):**
  - `MCP_AUTH_TOKEN` — strong random token (comma-separated for multiple tokens); required in `Authorization: Bearer <token>` header
  - `KALI_MCP_ALLOWED_TARGETS` — comma-separated authorized hosts/IPs/CIDRs for `kali` (e.g. `1.2.3.4,mydomain.com`)
  - `MCP_BASE_URL` *(optional)* — public base URL, e.g. `http://nl-ams06.altare.global:<port>`

## Health Endpoints

- `GET /_healthz` — liveness
- `GET /_readyz` — readiness and downstream server status

## Client Configuration (`mcp_config.json`)

```json
{
  "mcpServers": {
    "altare-kali": {
      "url": "http://<host>:<port>/kali/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_MCP_AUTH_TOKEN>"
      }
    },
    "altare-fetch": {
      "url": "http://<host>:<port>/fetch/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_MCP_AUTH_TOKEN>"
      }
    },
    "altare-duckduckgo": {
      "url": "http://<host>:<port>/duckduckgo/mcp",
      "headers": {
        "Authorization": "Bearer <YOUR_MCP_AUTH_TOKEN>"
      }
    }
  }
}
```

## Notes

- On rootless hosts (like Altare), Nmap must use TCP Connect flags (`-sT -Pn`).
- Always obtain explicit authorization before scanning any host or domain.
