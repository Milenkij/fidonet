#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_DIR/.env"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

PASS=0
FAIL=0

check() {
    local name="$1"
    local result="$2"
    if [ "$result" -eq 0 ]; then
        echo -e "  ${GREEN}[PASS]${NC} $name"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}[FAIL]${NC} $name"
        FAIL=$((FAIL + 1))
    fi
}

if [ -f "$ENV_FILE" ]; then
    source "$ENV_FILE"
fi

echo ""
echo -e "${CYAN}=== Fidonet Health Check ===${NC}"
echo ""

# ─── Docker containers ───
echo -e "${YELLOW}Docker containers:${NC}"

docker ps --filter name=fidonet-xray --format '{{.Status}}' | grep -q "Up"
check "XRay container running" $?

docker ps --filter name=fidonet-nginx --format '{{.Status}}' | grep -q "Up"
check "Nginx container running" $?

echo ""

# ─── Ports ───
echo -e "${YELLOW}Ports:${NC}"

ss -tlnp | grep -q ":443 "
check "Port 443 listening" $?

ss -tlnp | grep -q ":80 "
check "Port 80 listening" $?

ss -tlnp | grep -q ":8080 "
check "Port 8080 listening (Nginx fallback)" $?

ss -tlnp | grep -q ":8443 "
check "Port 8443 listening (XRay WS)" $?

echo ""

# ─── Fallback site ───
echo -e "${YELLOW}Fallback site:${NC}"

HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:8080/ 2>/dev/null)
[ "$HTTP_CODE" = "200" ]
check "Nginx fallback returns 200 (got: $HTTP_CODE)" $?

echo ""

# ─── HTTP redirect ───
echo -e "${YELLOW}HTTP redirect:${NC}"

HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1/ 2>/dev/null)
[ "$HTTP_CODE" = "301" ]
check "HTTP->HTTPS redirect (got: $HTTP_CODE)" $?

echo ""

# ─── XRay logs ───
echo -e "${YELLOW}XRay status:${NC}"

XRAY_LOGS=$(docker logs fidonet-xray --tail 5 2>&1)
echo "$XRAY_LOGS" | grep -qi "started"
check "XRay started successfully" $?

echo ""

# ─── External connectivity via WARP ───
echo -e "${YELLOW}WARP outbound:${NC}"

# Check if XRay can reach the internet through WARP
WARP_IP=$(docker exec fidonet-xray curl -s --max-time 10 https://ifconfig.co 2>/dev/null || echo "")
if [ -n "$WARP_IP" ] && [ "$WARP_IP" != "$SERVER_IP" ]; then
    check "WARP outbound active (exit IP: $WARP_IP)" 0
else
    check "WARP outbound active (got: ${WARP_IP:-timeout})" 1
fi

echo ""

# ─── Summary ───
TOTAL=$((PASS + FAIL))
echo -e "${CYAN}─────────────────────────────${NC}"
if [ "$FAIL" -eq 0 ]; then
    echo -e "${GREEN}All $TOTAL checks passed!${NC}"
else
    echo -e "${YELLOW}$PASS/$TOTAL checks passed, $FAIL failed${NC}"
fi
echo ""

exit $FAIL
