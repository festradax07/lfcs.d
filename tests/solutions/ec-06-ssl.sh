#!/usr/bin/env bash
# Solución automática de ec-06 (para `lab test`, no para practicar).
set -euo pipefail
D=/opt/lab/06
T=/etc/lab/tls
openssl x509 -in "$D/server.crt" -noout -enddate | cut -d= -f2 > /root/respuestas/06-expira
for k in key-a.pem key-b.pem; do
  if diff -q <(openssl x509 -in "$D/server.crt" -noout -pubkey) <(openssl pkey -in "$D/$k" -pubout) >/dev/null; then
    echo "$k" > /root/respuestas/06-clave
  fi
done
mkdir -p "$T"
(umask 077; openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$T/lab.key" 2>/dev/null)
openssl req -x509 -new -key "$T/lab.key" -out "$T/lab.crt" -days 365 \
  -subj "/CN=lab.internal" \
  -addext "subjectAltName=DNS:lab.internal,DNS:www.lab.internal" 2>/dev/null
