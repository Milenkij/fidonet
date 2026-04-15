#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_DIR/.env"
SUB_DIR="$PROJECT_DIR/subscription"

RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}[-] .env not found. Run 'make init' first.${NC}"
    exit 1
fi

source "$ENV_FILE"

SUB_TOKEN="${SUB_TOKEN:-654b83f6d9481746ee2b81a6630a37c0}"

# Validate required vars
for var in DOMAIN XRAY_UUID REALITY_PUBLIC_KEY REALITY_SHORT_ID WS_PATH SERVER_IP; do
    if [ -z "${!var}" ]; then
        echo -e "${RED}[-] Missing $var in .env${NC}"
        exit 1
    fi
done

mkdir -p "$SUB_DIR"

# ─── Generate VLESS links ───
CDN_LINK="vless://${XRAY_UUID}@${DOMAIN}:2083?encryption=none&security=tls&sni=${DOMAIN}&type=ws&host=${DOMAIN}&path=$(echo ${WS_PATH} | sed 's|/|%2F|g')#Fidonet-CDN"

REALITY_LINK="vless://${XRAY_UUID}@${SERVER_IP}:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.udemy.com&fp=chrome&pbk=${REALITY_PUBLIC_KEY}&sid=${REALITY_SHORT_ID}&type=tcp&headerType=none#Fidonet-REALITY"

# ─── Generate base64 subscription (standard format: one link per line, base64 encoded) ───
SUB_CONTENT=$(echo -e "${CDN_LINK}\n${REALITY_LINK}" | base64 -w 0 2>/dev/null || echo -e "${CDN_LINK}\n${REALITY_LINK}" | base64 | tr -d '\n')
echo "$SUB_CONTENT" > "$SUB_DIR/sub.txt"

# ─── Generate routing rules config (for clients that support rule import) ───
cat > "$SUB_DIR/routing.json" << 'ROUTING_EOF'
{
  "rules": [
    {
      "type": "field",
      "outboundTag": "direct",
      "domain": [
        "geosite:category-ru",
        "domain:ru",
        "domain:su",
        "domain:xn--p1ai",
        "domain:yandex.com",
        "domain:yandex.net",
        "domain:yastatic.net",
        "domain:sberbank.ru",
        "domain:sber.ru",
        "domain:gosuslugi.ru",
        "domain:mos.ru",
        "domain:nalog.gov.ru",
        "domain:pfr.gov.ru",
        "domain:vk.com",
        "domain:vk.me",
        "domain:vkontakte.ru",
        "domain:mail.ru",
        "domain:ok.ru",
        "domain:wildberries.ru",
        "domain:ozon.ru",
        "domain:avito.ru",
        "domain:kinopoisk.ru",
        "domain:ivi.ru",
        "domain:okko.tv",
        "domain:1c.ru",
        "domain:mts.ru",
        "domain:megafon.ru",
        "domain:beeline.ru",
        "domain:tele2.ru",
        "domain:tinkoff.ru",
        "domain:alfabank.ru",
        "domain:vtb.ru",
        "domain:gazprombank.ru",
        "domain:cbr.ru",
        "domain:hh.ru",
        "domain:2gis.ru",
        "domain:drom.ru",
        "domain:auto.ru",
        "domain:cian.ru",
        "domain:domclick.ru",
        "domain:ria.ru",
        "domain:rbc.ru",
        "domain:lenta.ru",
        "domain:rt.com"
      ]
    },
    {
      "type": "field",
      "outboundTag": "direct",
      "ip": [
        "geoip:ru",
        "geoip:private"
      ]
    },
    {
      "type": "field",
      "outboundTag": "block",
      "domain": [
        "geosite:category-ads-all"
      ]
    }
  ]
}
ROUTING_EOF

# ─── Generate setup page ───
cat > "$SUB_DIR/setup.html" << SETUP_EOF
<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Fidonet Setup</title>
    <style>
        :root { --bg: #0f0f0f; --surface: #1a1a1a; --text: #e8e8e8; --dim: #999; --accent: #6c63ff; --green: #4ade80; }
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; background: var(--bg); color: var(--text); line-height: 1.7; padding: 20px; }
        .container { max-width: 700px; margin: 0 auto; }
        h1 { font-size: 1.8em; margin: 40px 0 10px; background: linear-gradient(135deg, var(--accent), #a78bfa); -webkit-background-clip: text; -webkit-text-fill-color: transparent; }
        h2 { font-size: 1.2em; margin: 30px 0 15px; color: var(--accent); }
        .subtitle { color: var(--dim); margin-bottom: 30px; }
        .step { background: var(--surface); border-radius: 12px; padding: 20px; margin-bottom: 16px; }
        .step h3 { font-size: 1em; margin-bottom: 8px; }
        .step p { color: var(--dim); font-size: 0.95em; }
        .sub-url { background: #1e1e2e; border: 1px solid #333; border-radius: 8px; padding: 12px 16px; font-family: monospace; font-size: 0.85em; word-break: break-all; margin: 10px 0; cursor: pointer; position: relative; }
        .sub-url:hover { border-color: var(--accent); }
        .sub-url::after { content: 'tap to copy'; position: absolute; right: 12px; top: 12px; font-size: 0.75em; color: var(--dim); font-family: sans-serif; }
        .copied::after { content: 'copied!'; color: var(--green); }
        .qr-container { text-align: center; margin: 20px 0; background: white; border-radius: 12px; padding: 20px; display: inline-block; }
        .badge { display: inline-block; padding: 4px 10px; border-radius: 6px; font-size: 0.8em; font-weight: 600; margin-right: 6px; }
        .badge-ios { background: #1c1c1e; color: #0a84ff; }
        .badge-android { background: #1b2e1b; color: #4ade80; }
        .badge-mac { background: #1c1c2e; color: #a78bfa; }
        .badge-win { background: #2e2e1c; color: #facc15; }
        .platform { border-left: 3px solid var(--accent); padding-left: 16px; margin: 16px 0; }
        .warn { background: #2e1c1c; border: 1px solid #5c2020; border-radius: 8px; padding: 16px; margin: 20px 0; }
        .warn strong { color: #f87171; }
        a { color: var(--accent); text-decoration: none; }
        a:hover { text-decoration: underline; }
        .routing-info { background: var(--surface); border-radius: 12px; padding: 20px; margin: 16px 0; }
        .routing-info code { color: var(--green); }
    </style>
</head>
<body>
<div class="container">

<h1>Fidonet Setup</h1>
<p class="subtitle">Настройка защищённого подключения. Следуй шагам для своей платформы.</p>

<div class="warn">
    <strong>Не делись этой страницей.</strong> URL содержит секретный токен. Каждый, у кого есть эта ссылка, может подключиться к твоему туннелю.
</div>

<h2>Шаг 1. Установи приложение</h2>

<div class="platform">
    <p><span class="badge badge-ios">iOS</span> <strong>Streisand</strong> — <a href="https://apps.apple.com/app/streisand/id6450534064">App Store</a></p>
</div>
<div class="platform">
    <p><span class="badge badge-android">Android</span> <strong>v2rayNG</strong> — <a href="https://play.google.com/store/apps/details?id=com.v2ray.ang">Google Play</a> или <a href="https://github.com/2dust/v2rayNG/releases">GitHub</a></p>
</div>
<div class="platform">
    <p><span class="badge badge-mac">macOS</span> <strong>Nekoray</strong> — <a href="https://github.com/MatsuriDayo/nekoray/releases">GitHub</a></p>
</div>
<div class="platform">
    <p><span class="badge badge-win">Windows</span> <strong>v2rayN</strong> — <a href="https://github.com/2dust/v2rayN/releases">GitHub</a></p>
</div>

<h2>Шаг 2. Добавь подписку</h2>

<div class="step">
    <h3>Subscription URL (для всех платформ)</h3>
    <p>Скопируй этот URL и добавь как подписку в приложении:</p>
    <div class="sub-url" id="subUrl" onclick="copyUrl(this)">https://${DOMAIN}:2083/sub/${SUB_TOKEN}</div>
    <p style="margin-top:10px;font-size:0.85em;color:var(--dim);">
        <strong>iOS (Streisand):</strong> Settings → Subscribe → + → вставь URL<br>
        <strong>Android (v2rayNG):</strong> + → Import subscription → вставь URL<br>
        <strong>macOS (Nekoray):</strong> Preferences → Groups → New → Subscription URL<br>
        <strong>Windows (v2rayN):</strong> Subscription → Add → вставь URL
    </p>
</div>

<h2>Шаг 3. Настрой маршрутизацию</h2>

<div class="routing-info">
    <p>Российские сайты будут работать <strong>напрямую</strong> (без туннеля), остальные — через Чехию.</p>
    <p style="margin-top:10px;font-size:0.9em;color:var(--dim);">
        <strong>v2rayNG:</strong> Settings → Routing Settings → выбери <code>Customized rules</code>:<br>
        &nbsp;&nbsp;• Direct Domain: <code>geosite:category-ru</code><br>
        &nbsp;&nbsp;• Direct IP: <code>geoip:ru,geoip:private</code><br>
        &nbsp;&nbsp;• Blocked Domain: <code>geosite:category-ads-all</code><br><br>
        <strong>Streisand:</strong> Settings → Routing → Rule set → добавь правила:<br>
        &nbsp;&nbsp;• Domain rule: <code>geosite:category-ru</code> → Direct<br>
        &nbsp;&nbsp;• IP rule: <code>geoip:ru</code> → Direct<br><br>
        <strong>Nekoray / v2rayN:</strong> Preferences → Routing → Preset: добавь direct для <code>geosite:category-ru</code> и <code>geoip:ru</code>
    </p>
</div>

<h2>Шаг 4. Подключись</h2>

<div class="step">
    <h3>Готово!</h3>
    <p>Нажми кнопку подключения в приложении. Проверь:</p>
    <p style="margin-top:8px;">
        → <a href="https://ifconfig.co" target="_blank">ifconfig.co</a> — должен показать IP Cloudflare (не российский)<br>
        → <a href="https://yandex.ru" target="_blank">yandex.ru</a> — должен открыться напрямую (без туннеля)<br>
        → <a href="https://youtube.com" target="_blank">youtube.com</a> — должен открыться через туннель
    </p>
</div>

<h2>Два профиля</h2>
<div class="step">
    <p><strong>Fidonet-CDN</strong> — основной. Трафик через Cloudflare, максимальная маскировка.</p>
    <p><strong>Fidonet-REALITY</strong> — запасной. Прямое подключение к серверу, быстрее, но менее скрытен.</p>
    <p style="margin-top:8px;color:var(--dim);font-size:0.9em;">Используй CDN по умолчанию. Переключайся на REALITY если CDN тормозит.</p>
</div>

</div>

<script>
function copyUrl(el) {
    navigator.clipboard.writeText(el.textContent.trim()).then(() => {
        el.classList.add('copied');
        setTimeout(() => el.classList.remove('copied'), 2000);
    });
}
</script>
</body>
</html>
SETUP_EOF

echo -e "${GREEN}[+] Subscription files generated:${NC}"
echo "    $SUB_DIR/sub.txt       (base64 subscription)"
echo "    $SUB_DIR/routing.json  (routing rules)"
echo "    $SUB_DIR/setup.html    (setup page)"
echo ""
echo -e "${CYAN}Subscription URL:${NC}"
echo "    https://${DOMAIN}:2083/sub/${SUB_TOKEN}"
echo ""
echo -e "${CYAN}Setup page:${NC}"
echo "    https://${DOMAIN}:2083/setup/${SUB_TOKEN}"
