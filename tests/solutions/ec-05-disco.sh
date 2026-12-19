#!/usr/bin/env bash
# Solución automática de ec-05 (para `lab test`, no para practicar).
set -euo pipefail
shopt -s nullglob
# El directorio oculto más grande.
du -s /data/.[!.]* /data/*/.[!.]* | sort -rn | head -1 | cut -f2 > /root/respuestas/05-oculto
# El archivo borrado sigue abierto por log-shipper: reiniciarlo libera el espacio.
systemctl restart log-shipper.service
rm -f /data/logs/archivo/*
