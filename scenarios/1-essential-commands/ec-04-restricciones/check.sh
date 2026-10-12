#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

U=lab-api.service
pid() { systemctl show -p MainPID --value "$U"; }

responde() { [ "$(curl -s --max-time 3 localhost:8080)" = ok ]; }

limite_unidad() {
  local l
  l=$(systemctl show -p LimitNOFILESoft --value "$U")
  [ "$l" = infinity ] || [ "$l" -ge 4096 ]
}

limite_proceso() {
  local p s
  p=$(pid)
  [ "$p" -gt 0 ] || return 1
  s=$(awk '/^Max open files/ {print $4}' "/proc/$p/limits")
  [ "$s" = unlimited ] || [ "$s" -ge 4096 ]
}

legacy_fuera() {
  ! systemctl is-active --quiet legacy-proxy.service \
    && [[ $(systemctl is-enabled legacy-proxy.service 2>/dev/null) =~ ^(disabled|masked)$ ]]
}

respuesta_real() {
  local p
  p=$(pid)
  [ "$p" -gt 0 ] && answer_is 04-limite "$(awk '/^Max open files/ {print $4}' "/proc/$p/limits")"
}

check "lab-api.service activo" systemctl is-active --quiet "$U"
check "localhost:8080 responde ok" responde
check "LimitNOFILE>=4096 en la unidad" limite_unidad
check "el proceso en ejecución tiene ese límite" limite_proceso
check "legacy-proxy detenido y sin arranque al boot" legacy_fuera
check "límite soft leído del proceso" respuesta_real

summary
