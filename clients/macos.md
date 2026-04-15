# macOS Client Setup

## Recommended Apps

### Nekoray (free, open-source)
1. Download from https://github.com/MatsuriDayo/nekoray/releases
2. Choose `nekoray-*-macos-x64.dmg` (or arm64 for Apple Silicon)
3. Install and open

### V2Box (App Store, paid)
1. Search "V2Box" in App Store
2. Install and open

## Import Configuration

### Method 1: VLESS Link
1. Run `make links` on the server to get VLESS links
2. Copy the **CDN** link (primary) 
3. In Nekoray: Program -> Add profile from clipboard
4. In V2Box: tap "+" -> Import from clipboard

### Method 2: QR Code (V2Box)
1. Run `make links` on the server
2. Scan the QR code with V2Box

## Enable Tunnel (route all traffic)

### Nekoray
1. Go to Preferences -> TUN Mode
2. Enable "TUN Mode"
3. This routes ALL system traffic through the tunnel

### V2Box
1. Enable the VPN toggle
2. Allow VPN configuration when prompted

## Verify

1. Open https://ifconfig.co — should show Cloudflare IP, not your real IP
2. Open https://browserleaks.com/ip — check for WebRTC leaks
3. Access previously blocked resources

## Two Profiles

Import both links from `make links`:
- **Fidonet-CDN** — primary, use by default
- **Fidonet-REALITY** — fallback if CDN is slow/blocked

Switch between them in the app if needed.
