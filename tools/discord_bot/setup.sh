#!/usr/bin/env bash
# One-time setup for the Twiz Addons Discord bot on Linux (no Docker needed).
#   bash ~/TwizForever/tools/discord_bot/setup.sh
# Asks for the Discord bot token and the Claude API key, finds your server and
# #wow-dev by itself, installs the Python packages, and runs the bot in the
# background (systemd user service: starts at boot, restarts if it crashes).
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
BOT_DIR="$PWD"
CHANNEL_NAME="${CHANNEL_NAME:-wow-dev}"

echo "== Twiz Addons bot setup =="
git -C ../.. pull -q --ff-only || echo "(couldn't update from GitHub - carrying on)"

# current values from .env, if any
getv() { [ -f .env ] && grep -E "^$1=" .env | head -1 | cut -d= -f2- | sed 's/[[:space:]]*#.*//; s/[[:space:]]//g' || true; }
TOKEN="$(getv DISCORD_TOKEN)"; KEY="$(getv ANTHROPIC_API_KEY)"
GUILD="$(getv GUILD_ID)"; CHANNELS="$(getv CHANNEL_IDS)"

if [ -z "$TOKEN" ]; then
  echo
  echo "Discord bot token: discord.com/developers/applications > Twiz Addons > Bot > Reset Token > Copy"
  read -rsp "Paste it here (it won't show) and press Enter: " TOKEN; echo
fi
if [ -z "$KEY" ]; then
  echo
  echo "Claude API key: console.anthropic.com > API Keys > Create Key (starts with sk-ant-)"
  read -rsp "Paste it here (it won't show) and press Enter: " KEY; echo
fi
TOKEN="$(echo "$TOKEN" | tr -d '[:space:]')"; KEY="$(echo "$KEY" | tr -d '[:space:]')"
[ -n "$TOKEN" ] && [ -n "$KEY" ] || { echo "Both are needed - run this again."; exit 1; }

echo
echo "Checking the token and finding your server..."
FOUND="$(TOKEN="$TOKEN" CHANNEL_NAME="$CHANNEL_NAME" python3 - <<'PY'
import json, os, sys, urllib.request, urllib.error
def get(path):
    req = urllib.request.Request("https://discord.com/api/v10" + path, headers={
        "Authorization": "Bot " + os.environ["TOKEN"],
        "User-Agent": "DiscordBot (https://github.com/imtwiz/TwizForever, 1.0)"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)
try:
    me = get("/users/@me")
except urllib.error.HTTPError as e:
    print("ERR That token doesn't work (Discord said %s). Reset it and paste the new one." % e.code); sys.exit()
guilds = get("/users/@me/guilds")
if not guilds:
    print("ERR %s isn't in any server yet - open the invite link first." % me["username"]); sys.exit()
want = os.environ["CHANNEL_NAME"]
for g in guilds:
    for c in get("/guilds/%s/channels" % g["id"]):
        if c.get("name") == want and c.get("type") in (0, 5):
            print("OK %s %s %s %s" % (g["id"], c["id"], me["username"], g["name"].replace(" ", "_"))); sys.exit()
g = guilds[0]
print("OK %s - %s %s" % (g["id"], me["username"], g["name"].replace(" ", "_")))
PY
)"
case "$FOUND" in
  ERR*) echo "${FOUND#ERR }"; exit 1;;
  OK*) read -r _ GUILD CH BOTNAME SERVER <<<"$FOUND"
       [ "$CH" != "-" ] && CHANNELS="$CH"
       echo "Bot: $BOTNAME · Server: ${SERVER//_/ }"
       [ "$CH" != "-" ] && echo "Channel: #$CHANNEL_NAME" || echo "No #$CHANNEL_NAME found - the bot will answer in any channel";;
  *) echo "Couldn't reach Discord: $FOUND"; exit 1;;
esac

umask 077
cat > .env <<EOF
DISCORD_TOKEN=$TOKEN
ANTHROPIC_API_KEY=$KEY
GUILD_ID=$GUILD
CHANNEL_IDS=$CHANNELS
CLAUDE_MODEL=claude-haiku-5-5
PER_USER_PER_HOUR=20
REFRESH_MINUTES=15
EOF
umask 022
echo "Saved .env (only you can read it)."

echo "Installing Python packages..."
[ -x venv/bin/python ] || python3 -m venv venv
venv/bin/pip install -q --upgrade pip >/dev/null
venv/bin/pip install -q -r requirements.txt

echo "Starting the bot in the background..."
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/twizbot.service <<EOF
[Unit]
Description=Twiz Addons Discord bot
After=network-online.target
Wants=network-online.target

[Service]
WorkingDirectory=$BOT_DIR
ExecStart=$BOT_DIR/venv/bin/python -u bot.py
Restart=always
RestartSec=10

[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload
systemctl --user enable -q twizbot
systemctl --user restart twizbot
loginctl enable-linger "$USER" 2>/dev/null || true

for i in $(seq 1 45); do
  sleep 1
  LOG="$(journalctl --user -u twizbot --since "-2min" --no-pager -o cat 2>/dev/null || true)"
  if grep -q "logged in as" <<<"$LOG"; then
    echo
    grep "logged in as" <<<"$LOG" | tail -1
    echo "Done! Try /twiz or @$BOTNAME in #$CHANNEL_NAME."
    echo "Log: journalctl --user -u twizbot -f   ·   Stop: systemctl --user stop twizbot"
    exit 0
  fi
done
echo
echo "The bot didn't log in within 45 s. Last log lines:"
journalctl --user -u twizbot -n 20 --no-pager -o cat || true
exit 1
