#!/usr/bin/env bash
# Solución automática de ec-04 (para `lab test`, no para practicar).
set -euo pipefail
pid_puerto=$(ss -Htlnp 'sport = :8080' | grep -o 'pid=[0-9]*' | head -1 | cut -d= -f2)
unidad=$(ps -o unit= -p "$pid_puerto" | tr -d ' ')
systemctl disable --now "$unidad"

mkdir -p /etc/systemd/system/lab-api.service.d
printf '[Service]\nLimitNOFILE=4096\n' > /etc/systemd/system/lab-api.service.d/limits.conf
systemctl daemon-reload
systemctl reset-failed lab-api.service 2>/dev/null || true
systemctl restart lab-api.service
for _ in $(seq 20); do curl -s localhost:8080 >/dev/null && break; sleep 0.5; done

pid=$(systemctl show -p MainPID --value lab-api.service)
awk '/^Max open files/ {print $4}' "/proc/$pid/limits" > /root/respuestas/04-limite
