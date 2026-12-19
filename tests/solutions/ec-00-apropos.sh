#!/usr/bin/env bash
# Solución automática de ec-00 (para `lab test`, no para practicar).
set -euo pipefail
D=/opt/lab/00
mandb -q
expand "$D/datos.tsv" > "$D/datos.txt"
tac "$D/numeros.txt" > "$D/invertido.txt"
split -l 100 "$D/grande.txt" "$D/parte_"
echo 5 > /root/respuestas/00-seccion
echo prlimit > /root/respuestas/00-comando
