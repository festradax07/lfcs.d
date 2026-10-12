#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

U=heartbeat.service
prop() { systemctl show -p "$1" --value "$U"; }

reinicia() { [[ $(prop Restart) =~ ^(on-failure|on-abnormal|always)$ ]]; }

usuario_sistema() {
  local uid shell
  uid=$(id -u heartbeat) || return 1
  shell=$(getent passwd heartbeat | cut -d: -f7)
  [ "$uid" -lt 1000 ] && [[ $shell =~ (nologin|false)$ ]]
}

corre_como_heartbeat() {
  local pid
  pid=$(prop MainPID)
  [ "$pid" -gt 0 ] && [ "$(ps -o user= -p "$pid" | tr -d ' ')" = heartbeat ]
}

log_crece() {
  local antes
  antes=$(wc -l < /var/log/heartbeat.log) || return 1
  sleep 6
  [ "$(wc -l < /var/log/heartbeat.log)" -gt "$antes" ]
}

check "heartbeat.service activo" systemctl is-active --quiet "$U"
check "habilitado al boot" systemctl is-enabled --quiet "$U"
check "se reinicia ante fallas (Restart=)" reinicia
check "usuario de sistema heartbeat sin shell de login" usuario_sistema
check "el proceso corre como heartbeat" corre_como_heartbeat
check "el log sigue creciendo (espera 6 s)" log_crece

summary
