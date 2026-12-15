#!/usr/bin/env bash
cd "$(dirname "$0")"
[ -f config.json ] || echo '{"host":"auto","port":5000}' > config.json
PORT=$(node -p "try{require('./config.json').port||5000}catch(e){5000}" 2>/dev/null || echo 5000)
pkill -f "node server.js" 2>/dev/null && { echo "[*] stopped old server"; sleep 0.5; }
[ -d node_modules/ws ] || { echo "[*] installing ws"; npm install ws --silent || exit 1; }
node -e '
const net=require("./net"),fs=require("fs");
const f="config.json",c=JSON.parse(fs.readFileSync(f,"utf8"));
const ip=net.primary();
const known=net.all().map(o=>o.ip);
if(!c.host||c.host==="auto"||c.host==="127.0.0.1"||!known.includes(c.host)){
  c.host=ip;fs.writeFileSync(f,JSON.stringify(c,null,2));
  console.log("[*] host -> "+ip);
}else{console.log("[*] host kept: "+c.host);}
'
exec node server.js