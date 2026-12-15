#!/usr/bin/env bash
cd "$(dirname "$0")"
P=0; F=0
ok(){ echo -e "  \e[32mPASS\e[0m $1"; P=$((P+1)); }
no(){ echo -e "  \e[31mFAIL\e[0m $1"; F=$((F+1)); }
wn(){ echo -e "  \e[33mWARN\e[0m $1"; }

echo; echo "  diagnostics"; echo

for f in net.js server.js agent.js wsc.js pack.js stub.cs start.sh diag.sh; do
  [ -f "$f" ] && ok "$f present" || no "$f MISSING"
done

PORT=$(node -p "try{require('./config.json').port||5000}catch(e){5000}" 2>/dev/null)
HOST=$(node -p "try{require('./config.json').host}catch(e){''}" 2>/dev/null)
[ -n "$PORT" ] && ok "config port = $PORT" || no "config.json unreadable"

if [ -f net.js ]; then
  IP=$(node -p 'try{require("./net").primary()}catch(e){""}' 2>/dev/null)
  ALL=$(node -p 'try{require("./net").all().map(o=>o.ip).join(",")}catch(e){""}' 2>/dev/null)
else
  IP=""; ALL=""
fi
[ -n "$IP" ] || IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')
[ -n "$ALL" ] || ALL=$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | tr '\n' ',' | sed 's/,$//')
[ -n "$IP" ] && ok "primary interface = $IP" || no "no usable IPv4 interface (run: ip -4 -o addr show scope global)"
[ -n "$ALL" ] && echo "  interfaces: $ALL"

if [ -z "$HOST" ] || [ "$HOST" = "auto" ]; then wn "host is auto - resolved at runtime"
elif [ "$HOST" = "$IP" ]; then ok "config host matches primary ip"
elif echo ",$ALL," | grep -q ",$HOST,"; then wn "host $HOST is yours but not primary ($IP)"
else no "host $HOST is stale -> set \"host\": \"auto\" and restart"; fi

[ -f node.exe ] && ok "node.exe present ($(du -h node.exe | cut -f1))" || no "node.exe missing"
[ -d node_modules/ws ] && ok "ws module installed" || no "ws missing -> npm install ws"
command -v mcs >/dev/null && ok "mcs compiler present" || no "mcs missing -> sudo apt install mono-mcs"
grep -q WSL stub.cs 2>/dev/null && ok "stub.cs is the multi-host version" || no "stub.cs is old"
grep -q 'WSURL' pack.js 2>/dev/null && ok "pack.js is current" || no "pack.js is old"
grep -q 'STINGER:' server.js 2>/dev/null && ok "server.js has the udp beacon" || no "server.js is old"

ss -ltn 2>/dev/null | grep -q ":$PORT " && ok "listening on port $PORT" || no "nothing on $PORT (./start.sh)"
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw status | grep -q "$PORT" && ok "ufw allows $PORT" || no "ufw blocks $PORT -> sudo ufw allow $PORT/tcp"
else wn "ufw inactive (ok)"; fi
ss -lun 2>/dev/null | grep -q ':47823 ' && ok "beacon port 47823 open" || wn "beacon not bound (fine)"

if [ -n "$IP" ]; then
  curl -sf "http://$IP:$PORT/health" >/dev/null && ok "HTTP reachable on $IP" || no "HTTP not reachable on $IP"
  echo -n "  handshake self-test ... "
  timeout 6 node -e '
const WS=require("./wsc");
const u="ws://"+process.argv[1]+":"+process.argv[2]+"/agent?id=diag";
let d=0; const f=(c,t)=>{if(d)return;d=1;console.log(t);process.exit(c)};
setTimeout(()=>f(1,"TIMEOUT"),5000);
const w=new WS(u,()=>{f(0,"101 OK");w.close()},()=>{},()=>{});
' "$IP" "$PORT"
  [ $? -eq 0 ] && ok "agent handshake works" || no "agent handshake failed"
else
  wn "skipped network tests - no IP"
fi

echo; echo "  $P passed, $F failed"; echo
[ $F -eq 0 ] && echo "  clean - build a payload" || echo "  fix the FAILs first"