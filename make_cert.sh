#!/usr/bin/env bash
cd "$(dirname "$0")"
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 3650 -nodes \
  -subj "/CN=Microsoft Corporation/O=Microsoft Corporation/C=US"
openssl pkcs12 -export -out cert.pfx -inkey key.pem -in cert.pem -passout pass:
echo "cert.pem / key.pem / cert.pfx ready"