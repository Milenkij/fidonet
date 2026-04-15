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

if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}[-] .env not found. Run 'make init' first.${NC}"
    exit 1
fi

source "$ENV_FILE"

# Validate required vars
for var in DOMAIN XRAY_UUID REALITY_PUBLIC_KEY REALITY_SHORT_ID WS_PATH SERVER_IP; do
    if [ -z "${!var}" ]; then
        echo -e "${RED}[-] Missing $var in .env${NC}"
        exit 1
    fi
done

echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Client Connection Links${NC}"
echo -e "${GREEN}============================================${NC}"

# ─── CDN Path (primary) ───
# VLESS + WebSocket + TLS via Cloudflare
CDN_LINK="vless://${XRAY_UUID}@${DOMAIN}:2083?encryption=none&security=tls&sni=${DOMAIN}&type=ws&host=${DOMAIN}&path=$(echo ${WS_PATH} | sed 's|/|%2F|g')#Fidonet-CDN"

echo ""
echo -e "${CYAN}=== PRIMARY: CDN Path (Cloudflare) ===${NC}"
echo -e "${YELLOW}Use this by default — most resistant to blocking${NC}"
echo ""
echo -e "${GREEN}${CDN_LINK}${NC}"
echo ""

# ─── REALITY Path (fallback) ───
# VLESS + REALITY + TCP direct
REALITY_LINK="vless://${XRAY_UUID}@${SERVER_IP}:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.udemy.com&fp=chrome&pbk=${REALITY_PUBLIC_KEY}&sid=${REALITY_SHORT_ID}&type=tcp&headerType=none#Fidonet-REALITY"

echo -e "${CYAN}=== FALLBACK: REALITY Path (direct) ===${NC}"
echo -e "${YELLOW}Use if CDN is slow or blocked${NC}"
echo ""
echo -e "${GREEN}${REALITY_LINK}${NC}"
echo ""

# ─── QR Codes ───
if command -v qrencode &>/dev/null; then
    echo -e "${CYAN}=== QR: CDN Path ===${NC}"
    qrencode -t ANSIUTF8 "$CDN_LINK"
    echo ""
    echo -e "${CYAN}=== QR: REALITY Path ===${NC}"
    qrencode -t ANSIUTF8 "$REALITY_LINK"
else
    echo -e "${YELLOW}[!] Install qrencode for QR codes: apt install qrencode${NC}"
fi

echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Client apps:${NC}"
echo -e "${GREEN}============================================${NC}"
echo -e "  macOS:   Nekoray / V2Box"
echo -e "  Windows: Nekobox / v2rayN"
echo -e "  Android: v2rayNG"
echo -e "  iOS:     Streisand / FoXray"
echo ""
echo -e "  Import: copy the VLESS link or scan QR code"
echo ""
