#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare

purge_unit cache-warmer.service metrics-flush.service
rm -f "$ANS"/03-*

# Consumidor de CPU con Restart=always: matarlo no alcanza.
cat > /usr/local/bin/cache-warmer <<'EOF'
#!/bin/bash
while :; do :; done
EOF

# Escritor en disco: el que escribe es un hijo (dd), no el script.
cat > /usr/local/bin/metrics-flush <<'EOF'
#!/bin/bash
while :; do
  dd if=/dev/zero of=/var/tmp/.metrics.buf bs=1M count=20 conv=fsync status=none
  rm -f /var/tmp/.metrics.buf
  sleep 1
done
EOF
chmod 0755 /usr/local/bin/cache-warmer /usr/local/bin/metrics-flush

for u in cache-warmer metrics-flush; do
  cat > "/etc/systemd/system/$u.service" <<EOF
[Unit]
Description=Tarea interna $u

[Service]
ExecStart=/usr/local/bin/$u
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF
done

systemctl daemon-reload
systemctl enable --now cache-warmer.service metrics-flush.service >/dev/null 2>&1
echo "Escenario ec-03 listo."
