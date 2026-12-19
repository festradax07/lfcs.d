#!/usr/bin/env bash
# Solución automática de ec-02 (para `lab test`, no para practicar).
set -euo pipefail
chmod 0755 /usr/local/bin/heartbeat.sh
id heartbeat >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin heartbeat
touch /var/log/heartbeat.log
chown heartbeat: /var/log/heartbeat.log
cat > /etc/systemd/system/heartbeat.service <<'UNIT'
[Unit]
Description=Latido del laboratorio

[Service]
ExecStart=/usr/local/bin/heartbeat.sh
User=heartbeat
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl reset-failed heartbeat.service 2>/dev/null || true
systemctl enable --now heartbeat.service
