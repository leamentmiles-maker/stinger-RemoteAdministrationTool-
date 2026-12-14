#!/usr/bin/env bash
cd "$(dirname "$0")"
[ -f cert.pem ] || ./make_cert.sh
osslsigncode sign -certs cert.pem -key key.pem -n "Microsoft Edge Update" \
  -i https://microsoft.com -t http://timestamp.digicert.com -in "$1" -out "${1}.s"
mv "${1}.s" "$1"
echo "[+] signed $1"