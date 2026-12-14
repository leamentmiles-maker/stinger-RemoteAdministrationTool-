#!/usr/bin/env bash
cd "$(dirname "$0")"
P=0; F=0
ok(){ echo -e "  \e[32mPASS\e[0m $1"; P=$((P+1)); }
no(){ echo -e "  \e[31mFAIL\e[0m $1"; F=$((F+1)); }
wn(){ echo -e "  \e[33mWARN\e[0m $1"; }
echo; echo "  diagnostics"; echo
HOST=$(node -p "require('./config.json').host" 2>/dev/null)
PORT=$(node -p "require('./config.json').port" 2>/dev/null)
[ -n "$HOST" ] && ok "config host = $HOST" || no "config.json unreadable"
[ "$HOST" = "192.168.1.162" ] && ok "host matches your IP" || no "host is $HOST, expected 192.168.1.162"
IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}')
[ -n "$IP" ] && ok "this box is $IP" || wn "no default route (VM NAT?)"
[ "$IP" = "$HOST" ] && ok "host identity matches" || no "host $HOST != local $IP"
[ -f node.exe ] && ok "node.exe present ($(du -h node.exe | cut -f1))" || no "node.exe missing"
[ -d node_modules/ws ] && ok "ws module installed" || no "ws missing -> npm install ws"
command -v mcs >/dev/null && ok "mcs compiler present" || no "mcs missing -> sudo apt install mono-mcs"
grep -q MKO stub.cs && ok "stub.cs is the FIXED version" || no "stub.cs is the OLD broken version"
grep -q 'round-trip mismatch' pack.js && ok "pack.js is current" || no "pack.js is the OLD version"
grep -q probe.html server.js && ok "server.js is current" || no "server.js is the OLD version"
grep -q uncaughtException agent.js && ok "agent.js is current" || no "agent.js is the OLD version"
ss -ltn 2>/dev/null | grep -q ":$PORT " && ok "listening on port $PORT" || no "nothing on $PORT"
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw status | grep -q "$PORT" && ok "ufw allows $PORT" || no "ufw blocks $PORT -> sudo ufw allow $PORT/tcp"
else wn "ufw inactive (ok)"; fi
curl -sf "http://$HOST:$PORT/health" >/dev/null && ok "HTTP reachable" || no "HTTP not reachable"
echo -n "  handshake self-test ... "
timeout 6 node -e '
const WS=require("./wsc");
const u="ws://"+process.argv[1]+":"+process.argv[2]+"/agent?id=diag";
let d=0; const f=(c,t)=>{if(d)return;d=1;console.log(t);process.exit(c)};
setTimeout(()=>f(1,"TIMEOUT"),5000);
const w=new WS(u,()=>{f(0,"101 OK");w.close()},()=>{},()=>{});
' "$HOST" "$PORT"
[ $? -eq 0 ] && ok "agent handshake works" || no "agent handshake failed"
echo; echo "  $P passed, $F failed"; echo
[ $F -eq 0 ] && echo "  clean - build a payload" || echo "  fix the FAILs first"
