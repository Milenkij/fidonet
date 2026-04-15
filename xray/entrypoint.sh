#!/bin/bash
set -e

CONFIG_TEMPLATE="/etc/xray/config.json.template"
CONFIG_OUTPUT="/etc/xray/config.json"

if [ ! -f "$CONFIG_TEMPLATE" ]; then
    echo "ERROR: Config template not found at $CONFIG_TEMPLATE"
    exit 1
fi

# Validate required env vars
for var in XRAY_UUID REALITY_PRIVATE_KEY REALITY_SHORT_ID WS_PATH WARP_PRIVATE_KEY WARP_ADDRESS_V4 WARP_ADDRESS_V6 WARP_PEER_PUBLIC_KEY; do
    if [ -z "${!var}" ]; then
        echo "ERROR: Required environment variable $var is not set"
        echo "Run 'make init' first to generate configuration"
        exit 1
    fi
done

echo "==> Generating XRay config from template..."
envsubst < "$CONFIG_TEMPLATE" > "$CONFIG_OUTPUT"

echo "==> Starting XRay..."
exec xray run -config "$CONFIG_OUTPUT"
