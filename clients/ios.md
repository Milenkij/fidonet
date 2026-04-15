# iOS / iPhone Client Setup

## Recommended Apps

### Streisand (free, App Store)
1. Search "Streisand" in App Store
2. Install and open

### FoXray (free, App Store)
1. Search "FoXray" in App Store
2. Install and open

### V2Box (paid, App Store)
1. Search "V2Box" in App Store
2. Install and open

> Note: if apps are not available in your regional App Store, 
> you may need an Apple ID from a different region (e.g. Kazakhstan, Turkey).

## Import Configuration

### Method 1: QR Code (easiest)
1. Run `make links` on the server
2. In Streisand/FoXray: tap "+" or scan icon -> Scan QR code
3. Scan the CDN QR code

### Method 2: VLESS Link
1. Copy the VLESS link from `make links`
2. In Streisand: tap "+" -> Add from clipboard
3. In FoXray: tap "+" -> Import from clipboard

## Enable Tunnel

1. Tap the connect/start button
2. Allow VPN configuration when prompted
3. VPN icon appears in the status bar when active

## Verify

1. Open https://ifconfig.co in Safari — should show Cloudflare IP
2. Access previously blocked resources

## Two Profiles

Import both links:
- **Fidonet-CDN** — primary, use by default
- **Fidonet-REALITY** — fallback, switch if CDN is slow
