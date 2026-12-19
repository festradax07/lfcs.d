#!/usr/bin/env bash
# Solución automática de ec-03 (para `lab test`, no para practicar).
set -euo pipefail
# De PID a unidad. CPU: el proceso con más %CPU. Disco: el dd que escribe vive ~0,1 s,
# así que se reintenta hasta agarrarlo; el dd está en el cgroup de la misma unidad.
cpu_pid=$(ps -eo pid=,pcpu= --sort=-pcpu | awk 'NR==1 {print $1}')
cpu_unit=$(ps -o unit= -p "$cpu_pid" | tr -d ' ')
io_unit=
for _ in $(seq 50); do
  dd_pid=$(pgrep -n -x dd || true)
  if [ -n "$dd_pid" ]; then
    io_unit=$(ps -o unit= -p "$dd_pid" 2>/dev/null | tr -d ' ' || true)
    [ -n "$io_unit" ] && break
  fi
  sleep 0.1
done
[ -n "$cpu_unit" ] && [ -n "$io_unit" ]
echo "$cpu_unit" > /root/respuestas/03-cpu
echo "$io_unit" > /root/respuestas/03-io

systemctl disable --now "$cpu_unit"
# mask no sirve acá: la unidad está en /etc/systemd/system, donde iría el symlink.
mkdir -p "/etc/systemd/system/$io_unit.d"
printf '[Service]\nNice=15\n' > "/etc/systemd/system/$io_unit.d/nice.conf"
systemctl daemon-reload
systemctl restart "$io_unit"
