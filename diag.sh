#!/usr/bin/env bash
cd "$(dirname "$0")"
P=0; F=0
ok(){ echo -e "  \e[32mPASS\e[0m $1"; P=$((P+1)); }
no(){ echo -e "  \e[31mFAIL\e[0m $1"; F=$((F+1)); }
wn(){ echo -e "  \e[33mWARN\e[0m $1"; }

echo; echo "  diagnostics"; echo

HOST=$(node -p "try{require('./config.json').host}catch(e){''}" 2>/dev/null)
PORT=$(node -p "try{require('./config.json').port||5000}catch(e){5000}" 2>/dev/null)
IP=$(node -p 'require("./net").primary()' 2>/dev/null)
ALL=$(node -p 'require("./net").all().map(o=>o.ip).join(",")' 2>/dev/null)

[ -n "$PORT" ] && ok "config port = $PORT" || no "config.json unreadable"
[ -n "$IP" ] && ok "primary interface = $IP" || no "no usable IPv4 interface"
[ -n "$ALL" ] && echo "  interfaces: $ALL"

if [ -z "$HOST" ] || [ "$HOST" = "auto" ]; then wn "host is auto - resolved to $IP at runtime"
elif [ "$HOST" = "$IP" ]; then ok "config host matches primary ip"
elif echo ",$ALL," | grep -q ",$HOST,"; then wn "host $HOST is one of yours but not primary ($IP)"
else no "host $HOST is not on this machine (stale) -> set \"host\": \"auto\" and restart"; fi

[ -f node.exe ] && ok "node.exe present ($(du -h node.exe | cut -f1))" || no "node.exe missing"
[ -d node_modules/ws ] && ok "ws module installed" || no "ws missing -> npm install ws"
command -v mcs >/dev/null && ok "mcs compiler present" || no "mcs missing -> sudo apt install mono-mcs"
[ -f net.js ] && ok "net.js present" || no "net.js missing (auto-ip module)"
grep -q WSL stub.cs && ok "stub.cs is the multi-host version" || no "stub.cs is the old single-host version"
grep -q 'WSURL' pack.js && ok "pack.js is current" || no "pack.js is old"
grep -q 'STINGER:' server.js && ok "server.js has the udp beacon" || no "server.js is old"

ss -ltn 2>/dev/null | grep -q ":$PORT " && ok "listening on port $PORT" || no "nothing on $PORT (./start.sh)"
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw status | grep -q "$PORT" && ok "ufw allows $PORT" || no "ufw blocks $PORT -> sudo ufw allow $PORT/tcp"
else wn "ufw inactive (ok)"; fi
ss -lun 2>/dev/null | grep -q ':47823 ' && ok "beacon port 47823 open" || wn "beacon not bound (udp blocked is fine)"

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

echo; echo "  $P passed, $F failed"; echo
[ $F -eq 0 ] && echo "  clean - build a payload" || echo "  fix the FAILs first"
