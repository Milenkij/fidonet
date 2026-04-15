# Windows Client Setup

## Recommended Apps

### v2rayN (free, open-source)
1. Download from https://github.com/2dust/v2rayN/releases
2. Choose `v2rayN-windows-64-SelfContained.zip`
3. Extract and run `v2rayN.exe`

### Nekobox (free, open-source)
1. Download from https://github.com/MatsuriDayo/nekoray/releases
2. Choose `nekobox-*-windows-x64.zip`
3. Extract and run

## Import Configuration

1. Run `make links` on the server to get VLESS links
2. Copy the **CDN** link (primary)
3. In v2rayN: right-click tray icon -> Import from clipboard
4. In Nekobox: Program -> Add profile from clipboard

## Enable Tunnel (route all traffic)

### v2rayN
1. Right-click tray icon -> System Proxy -> Set system proxy
2. For TUN mode (recommended): Settings -> Enable TUN mode

### Nekobox
1. Preferences -> TUN Mode -> Enable

## Verify

1. Open https://ifconfig.co — should show Cloudflare IP
2. Open https://browserleaks.com/ip — check for WebRTC leaks
3. Access previously blocked resources

## Two Profiles

Import both links:
- **Fidonet-CDN** — primary, use by default
- **Fidonet-REALITY** — fallback if CDN is slow/blocked
