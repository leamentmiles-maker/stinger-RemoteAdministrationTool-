#!/usr/bin/env bash
cd "$(dirname "$0")"
[ -f config.json ] || echo '{}' > config.json
PORT=$(node -p "try{require('./config.json').port||5000}catch(e){5000}" 2>/dev/null || echo 5000)
pkill -f "node server.js" 2>/dev/null && { echo "[*] stopped old server"; sleep 0.5; }
[ -d node_modules/ws ] || { echo "[*] installing ws"; npm install ws --silent || exit 1; }
IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}')
[ -n "$IP" ] && node -e "const f='config.json',c=require('./'+f);if(!c.host||c.host==='127.0.0.1'){c.host='$IP';require('fs').writeFileSync(f,JSON.stringify(c,null,2))}"
exec node server.js