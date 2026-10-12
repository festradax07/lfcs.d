#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare
set -e

D=/opt/lab/06
rm -rf "$D" /etc/lab/tls "$ANS"/06-*
mkdir -p "$D"
cd "$D"

openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out real.pem 2>/dev/null
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out falsa.pem 2>/dev/null
openssl req -x509 -new -key real.pem -out server.crt -days "$((RANDOM % 300 + 30))" \
  -subj "/C=AR/O=Laboratorio LFCS/CN=api.lab.local" 2>/dev/null

# Qué archivo es la clave correcta cambia en cada setup.
if (( RANDOM % 2 )); then
  mv real.pem key-a.pem; mv falsa.pem key-b.pem
else
  mv real.pem key-b.pem; mv falsa.pem key-a.pem
fi
chmod 0600 key-*.pem
echo "Escenario ec-06 listo."
