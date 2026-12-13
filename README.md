# Fidonet — Ultimate Tunnel Stack

## Shadowrocket: управляемые правила

Состояние на 13 декабря 2026, выполненные проверки и ограничения описаны в
[журнале Shadowrocket](docs/operations/2026-12-13-shadowrocket-routing-status.md).
Приватный конфиг и URL хранятся вне Git в основной папке `.local/shadowrocket/`.

Dockerized XRay + Nginx + Cloudflare CDN + WARP tunnel with two connection channels.

## Architecture

```
Client (RU)
    │  HTTPS (port 443)
    ▼
Cloudflare CDN          ← blocking this = breaking half the internet
    │  WebSocket / TLS
    ▼
Server (CZ, port 443)
    │
    ├─► XRay (VLESS + REALITY)
    │       │
    │       └─► Cloudflare WARP ──► Internet
    │              (clean residential IP)
    │
    └─► Nginx (fallback site)
            (active probing sees a real website)
```

**Two channels:**
- **CDN** (primary): Client → Cloudflare → XRay (WebSocket) → WARP → Internet
- **REALITY** (fallback): Client → XRay (REALITY, direct) → WARP → Internet

## Quick Start

```bash
# 1. Clone to your server
git clone <repo-url> fidonet && cd fidonet

# 2. Initialize (generates keys, UUID, WARP config, .env)
make init

# 3. Configure Cloudflare DNS (follow the instructions printed by init)
#    - A record: milenkiy.pro -> server IP (Proxy: ON)
#    - SSL/TLS: Full (Strict)
#    - Network → WebSockets: ON

# 4. Get Cloudflare Origin CA certificate
#    Dashboard → SSL/TLS → Origin Server → Create Certificate
#    Save as nginx/certs/cert.pem and nginx/certs/key.pem

# 5. Start
make up

# 6. Get client links + QR codes
make links

# 7. Verify
make health
```

## Commands

| Command | Description |
|---------|-------------|
| `make init` | First-time setup (keys, WARP, .env) |
| `make up` | Build and start all containers |
| `make down` | Stop all containers |
| `make restart` | Restart all containers |
| `make logs` | Follow all logs |
| `make logs-xray` | Follow XRay logs |
| `make links` | Generate VLESS links + QR codes |
| `make health` | Run health check |
| `make status` | Show container status |
| `make clean` | Remove everything |

## Client Apps

| Platform | App | Link |
|----------|-----|------|
| macOS | Nekoray / V2Box | [clients/macos.md](clients/macos.md) |
| Windows | v2rayN / Nekobox | [clients/windows.md](clients/windows.md) |
| Android | v2rayNG | [clients/android.md](clients/android.md) |
| iOS | Streisand / FoXray | [clients/ios.md](clients/ios.md) |

## Stack

- **XRay-core** — VLESS + REALITY + WebSocket transport
- **Nginx** — fallback site + HTTP redirect
- **Cloudflare CDN** — traffic masking, IP hiding
- **Cloudflare WARP** — clean exit IP (not flagged as datacenter)
- **Watchtower** — auto-update Nginx image
- **Docker Compose** — orchestration

## Troubleshooting

### XRay won't start
```bash
docker logs fidonet-xray
```
Check that all `.env` variables are set. Run `make init` if needed.

### Port 443 already in use
```bash
ss -tlnp | grep :443
```
Stop whatever is using port 443 (e.g. Apache, another Nginx).

### WARP not working (exit IP = server IP)
Check XRay logs for WireGuard errors. WARP keys may have expired — re-run `make init`.

### Cloudflare shows 522/524 errors
- Verify Nginx is running: `docker ps`
- Check that port 443 is open in firewall: `ufw status`
- Verify Origin CA cert is in `nginx/certs/`

### Can't connect from client
- Verify the VLESS link is correct: `make links`
- Try the REALITY link if CDN link doesn't work
- Check client app logs for errors
