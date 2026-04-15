#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_DIR/.env"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

print_step() { echo -e "\n${CYAN}[*] $1${NC}"; }
print_ok()   { echo -e "${GREEN}[+] $1${NC}"; }
print_warn() { echo -e "${YELLOW}[!] $1${NC}"; }
print_err()  { echo -e "${RED}[-] $1${NC}"; }

# ─── Check prerequisites ───
print_step "Checking prerequisites..."

if ! command -v docker &>/dev/null; then
    print_err "Docker not found. Install it first:"
    echo "  curl -fsSL https://get.docker.com | sh"
    exit 1
fi
print_ok "Docker found"

if ! docker compose version &>/dev/null; then
    print_err "Docker Compose V2 not found."
    exit 1
fi
print_ok "Docker Compose found"

# ─── Check if .env already exists ───
if [ -f "$ENV_FILE" ]; then
    print_warn ".env already exists!"
    read -p "Overwrite? (y/N): " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Aborted."
        exit 0
    fi
fi

# ─── Get domain ───
print_step "Configuration"
read -p "Enter your domain (e.g. tunnel.example.com): " DOMAIN
if [ -z "$DOMAIN" ]; then
    print_err "Domain cannot be empty"
    exit 1
fi

# ─── Detect server IP ───
print_step "Detecting server IP..."
SERVER_IP=$(curl -s4 ifconfig.co || curl -s4 icanhazip.com || echo "")
if [ -z "$SERVER_IP" ]; then
    read -p "Could not detect IP. Enter server IP manually: " SERVER_IP
fi
print_ok "Server IP: $SERVER_IP"

# ─── Build temporary XRay for key generation ───
print_step "Building XRay container for key generation..."
docker build -t fidonet-xray-temp "$PROJECT_DIR/xray" -q

# ─── Generate UUID ───
print_step "Generating VLESS UUID..."
XRAY_UUID=$(docker run --rm fidonet-xray-temp xray uuid)
print_ok "UUID: $XRAY_UUID"

# ─── Generate REALITY keypair ───
print_step "Generating REALITY keypair..."
REALITY_OUTPUT=$(docker run --rm fidonet-xray-temp xray x25519)
REALITY_PRIVATE_KEY=$(echo "$REALITY_OUTPUT" | grep "Private" | awk '{print $NF}')
REALITY_PUBLIC_KEY=$(echo "$REALITY_OUTPUT" | grep "Public" | awk '{print $NF}')
print_ok "Private key: ${REALITY_PRIVATE_KEY:0:10}..."
print_ok "Public key: $REALITY_PUBLIC_KEY"

# ─── Generate SHORT_ID ───
REALITY_SHORT_ID=$(openssl rand -hex 8)
print_ok "Short ID: $REALITY_SHORT_ID"

# ─── Generate random WS path ───
WS_PATH="/ws-$(openssl rand -hex 8)"
print_ok "WebSocket path: $WS_PATH"

# ─── Register Cloudflare WARP ───
print_step "Registering Cloudflare WARP..."

# Install wgcf if not present
if ! command -v wgcf &>/dev/null; then
    print_step "Installing wgcf..."
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) WGCF_ARCH="amd64" ;;
        aarch64) WGCF_ARCH="arm64" ;;
        *) print_err "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    curl -sL "https://github.com/ViRb3/wgcf/releases/latest/download/wgcf_linux_${WGCF_ARCH}" -o /usr/local/bin/wgcf
    chmod +x /usr/local/bin/wgcf
    print_ok "wgcf installed"
fi

# Register and generate WARP config
cd "$PROJECT_DIR"
if [ ! -f wgcf-account.toml ]; then
    wgcf register --accept-tos
fi
wgcf generate
print_ok "WARP config generated"

# Parse WARP config
WARP_PRIVATE_KEY=$(grep "PrivateKey" wgcf-profile.conf | awk '{print $3}')
WARP_PEER_PUBLIC_KEY=$(grep "PublicKey" wgcf-profile.conf | awk '{print $3}')
WARP_ADDRESS_V4=$(grep "Address" wgcf-profile.conf | grep -v ":" | awk '{print $3}' | cut -d'/' -f1)
WARP_ADDRESS_V6=$(grep "Address" wgcf-profile.conf | grep ":" | awk '{print $3}' | cut -d'/' -f1)
WARP_ENDPOINT="engage.cloudflareclient.com:2408"

print_ok "WARP Private Key: ${WARP_PRIVATE_KEY:0:10}..."
print_ok "WARP IPv4: $WARP_ADDRESS_V4"
print_ok "WARP IPv6: $WARP_ADDRESS_V6"

# ─── Write .env ───
print_step "Writing .env file..."
cat > "$ENV_FILE" << EOF
# === Domain ===
DOMAIN=${DOMAIN}

# === XRay VLESS ===
XRAY_UUID=${XRAY_UUID}
REALITY_PRIVATE_KEY=${REALITY_PRIVATE_KEY}
REALITY_PUBLIC_KEY=${REALITY_PUBLIC_KEY}
REALITY_SHORT_ID=${REALITY_SHORT_ID}
REALITY_SNI=www.microsoft.com
REALITY_SERVER_NAME=www.microsoft.com

# === WebSocket path ===
WS_PATH=${WS_PATH}

# === Cloudflare WARP ===
WARP_PRIVATE_KEY=${WARP_PRIVATE_KEY}
WARP_PEER_PUBLIC_KEY=${WARP_PEER_PUBLIC_KEY}
WARP_ADDRESS_V4=${WARP_ADDRESS_V4}
WARP_ADDRESS_V6=${WARP_ADDRESS_V6}
WARP_ENDPOINT=${WARP_ENDPOINT}

# === Server ===
SERVER_IP=${SERVER_IP}
EOF
print_ok ".env written"

# ─── Clean up temp image ───
docker rmi fidonet-xray-temp -f &>/dev/null || true

# ─── Firewall ───
print_step "Configuring firewall (ufw)..."
if command -v ufw &>/dev/null; then
    ufw allow 22/tcp
    ufw allow 80/tcp
    ufw allow 443/tcp
    ufw --force enable
    print_ok "Firewall configured: 22, 80, 443 open"
else
    print_warn "ufw not found — configure firewall manually"
fi

# ─── Summary ───
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Initialization complete!${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo -e "Next steps:"
echo -e "  1. ${YELLOW}Configure Cloudflare DNS:${NC}"
echo -e "     Add A record: ${CYAN}${DOMAIN}${NC} -> ${CYAN}${SERVER_IP}${NC} (Proxy: ON)"
echo -e "     SSL/TLS mode: Full (Strict)"
echo -e "     Network -> WebSockets: ON"
echo ""
echo -e "  2. ${YELLOW}Get Cloudflare Origin CA certificate:${NC}"
echo -e "     Dashboard -> SSL/TLS -> Origin Server -> Create Certificate"
echo -e "     Save as: ${CYAN}nginx/certs/cert.pem${NC} and ${CYAN}nginx/certs/key.pem${NC}"
echo ""
echo -e "  3. ${YELLOW}Start the stack:${NC}"
echo -e "     ${CYAN}make up${NC}"
echo ""
echo -e "  4. ${YELLOW}Generate client links:${NC}"
echo -e "     ${CYAN}make links${NC}"
echo ""
echo -e "  Your REALITY public key (needed for clients):"
echo -e "  ${CYAN}${REALITY_PUBLIC_KEY}${NC}"
