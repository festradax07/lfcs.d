#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare

D=/opt/lab/00
rm -rf "$D" "$ANS"/00-*
mkdir -p "$D"

# Romper: sin índice, apropos/whatis no devuelven nada.
rm -rf /var/cache/man/*

printf 'id\tnombre\tservicio\n1\tana\tnginx\n2\tleo\tpostgres\n3\tmia\tredis\n' > "$D/datos.tsv"
seq 1 20 > "$D/numeros.txt"
seq -f 'línea %g' 1 450 > "$D/grande.txt"

echo "Escenario ec-00 listo."
