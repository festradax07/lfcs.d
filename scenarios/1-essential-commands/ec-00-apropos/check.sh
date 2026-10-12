#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

D=/opt/lab/00

apropos_funciona() { apropos partition | grep -q .; }

expand_ok() {
  [ -f "$D/datos.txt" ] && ! grep -q $'\t' "$D/datos.txt" \
    && diff -q <(expand "$D/datos.tsv") "$D/datos.txt"
}

tac_ok() { [ -f "$D/invertido.txt" ] && diff -q <(tac "$D/numeros.txt") "$D/invertido.txt"; }

split_ok() {
  local partes f
  partes=("$D"/parte_*)
  [ -e "${partes[0]}" ] || return 1
  for f in "${partes[@]}"; do
    [ "$(wc -l < "$f")" -le 100 ] || return 1
  done
  [ "${#partes[@]}" -eq 5 ] && diff -q <(cat "${partes[@]}") "$D/grande.txt"
}

check "apropos vuelve a encontrar resultados" apropos_funciona
check "datos.txt sin tabulaciones (equivalente a expand)" expand_ok
check "invertido.txt con las líneas en orden inverso" tac_ok
check "grande.txt partido en 5 archivos de hasta 100 líneas" split_ok
check "sección del formato de /etc/fstab" answer_is 00-seccion 5
check "comando para límites de un proceso en ejecución" answer_is 00-comando prlimit

summary
