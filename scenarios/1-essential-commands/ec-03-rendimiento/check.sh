#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

cpu_unit=cache-warmer.service
io_unit=metrics-flush.service

sin_volver() {
  ! systemctl is-active --quiet "$cpu_unit" \
    && [[ $(systemctl is-enabled "$cpu_unit" 2>/dev/null) =~ ^(disabled|masked)$ ]]
}

sigue_muerto() { sleep 4; ! systemctl is-active --quiet "$cpu_unit"; }

nice_persistente() {
  local n
  n=$(systemctl show -p Nice --value "$io_unit")
  [ -n "$n" ] && [ "$n" -ge 15 ] && systemctl is-enabled --quiet "$io_unit"
}

nice_aplicado() {
  local pid
  pid=$(systemctl show -p MainPID --value "$io_unit")
  [ "$pid" -gt 0 ] && [ "$(ps -o ni= -p "$pid" | tr -d ' ')" -ge 15 ]
}

check "unidad que consume CPU identificada" answer_is 03-cpu "$cpu_unit"
check "detenida y deshabilitada (o enmascarada)" sin_volver
check "no reaparece a los 4 s (Restart=always no la levanta)" sigue_muerto
check "unidad que escribe en disco identificada" answer_is 03-io "$io_unit"
check "metrics-flush sigue activa" systemctl is-active --quiet "$io_unit"
check "Nice>=15 configurado en la unidad y habilitada" nice_persistente
check "el proceso en ejecución tiene nice>=15" nice_aplicado

summary
