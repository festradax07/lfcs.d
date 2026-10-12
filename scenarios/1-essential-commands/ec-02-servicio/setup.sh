#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare

purge_unit heartbeat.service
userdel heartbeat >/dev/null 2>&1 || true
rm -f /var/log/heartbeat.log

cat > /usr/local/bin/heartbeat.sh <<'EOF'
#!/bin/bash
while true; do
  echo "$(date -Is) latido" >> /var/log/heartbeat.log
  sleep 5
done
EOF
chmod 0644 /usr/local/bin/heartbeat.sh   # roto: sin permiso de ejecución

# Roto: ruta equivocada y sin sección [Install].
cat > /etc/systemd/system/heartbeat.service <<'EOF'
[Unit]
Description=Latido del laboratorio

[Service]
ExecStart=/usr/local/bin/heartbeat
EOF

systemctl daemon-reload
systemctl start heartbeat.service >/dev/null 2>&1 || true
echo "Escenario ec-02 listo."
