# Android Client Setup

## Recommended App

### v2rayNG (free, open-source)
1. Install from Google Play: search "v2rayNG"
2. Or download APK from https://github.com/2dust/v2rayNG/releases

## Import Configuration

### Method 1: QR Code (easiest)
1. Run `make links` on the server
2. In v2rayNG: tap "+" -> Scan QR code
3. Scan the CDN QR code

### Method 2: VLESS Link
1. Copy the VLESS link from `make links`
2. In v2rayNG: tap "+" -> Import from clipboard

## Enable Tunnel

1. Tap the "V" button at the bottom to connect
2. Allow VPN permission when prompted
3. A key icon appears in the status bar when active

## Per-App VPN (optional)

To only route specific apps through the tunnel:
1. Tap menu (three dots) -> Settings
2. Per-app proxy -> Enable
3. Select the apps you want to route through the tunnel

## Verify

1. Open https://ifconfig.co in browser — should show Cloudflare IP
2. Access previously blocked resources

## Two Profiles

Import both links:
- **Fidonet-CDN** — primary, use by default
- **Fidonet-REALITY** — fallback, switch if CDN is slow
