#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

uso_bajo() {
  local pct
  pct=$(df --output=pcent /data | tail -1 | tr -dc '0-9')
  [ -n "$pct" ] && [ "$pct" -lt 50 ]
}

actual_intacto() { sha256sum --quiet -c "$LAB_STATE/05-actual.sha256"; }

sin_borrados_abiertos() {
  # +L1: archivos abiertos con 0 links (borrados). Sin -a, lsof une las condiciones con O
  # y lista también todo lo abierto en /data; con -a exige las dos.
  ! lsof -nP -a +L1 /data 2>/dev/null | grep -q /data
}

oculto() { local a; a=$(answer 05-oculto); [ "${a%/}" = /data/cache/.tmp ]; }

check "/data por debajo del 50 %" uso_bajo
check "logs vigentes intactos" actual_intacto
check "log-shipper.service activo" systemctl is-active --quiet log-shipper.service
check "sin archivos borrados retenidos en /data" sin_borrados_abiertos
check "directorio oculto más grande" oculto

summary
