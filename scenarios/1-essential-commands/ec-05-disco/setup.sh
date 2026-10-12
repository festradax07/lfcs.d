#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare

IMG=$LAB_STATE/05-data.img
purge_unit log-shipper.service
umount /data >/dev/null 2>&1 || true
rm -f "$IMG" "$LAB_STATE/05-escrito" "$ANS"/05-*

# Un filesystem chico y aislado para no llenar el disco real de la VM.
truncate -s 200M "$IMG"
mkfs.ext4 -q -F "$IMG"
mkdir -p /data
mount -o loop "$IMG" /data

mkdir -p /data/logs/actual /data/logs/archivo /data/cache/.tmp
for i in 1 2 3 4 5 6; do head -c 10M /dev/urandom > "/data/logs/archivo/app.log.$i"; done
head -c 50M /dev/urandom > /data/cache/.tmp/blob.bin
for f in app error acceso; do head -c 1M /dev/urandom | base64 > "/data/logs/actual/$f.log"; done
sha256sum /data/logs/actual/* > "$LAB_STATE/05-actual.sha256"

# El shipper escribe 60M la primera vez y "alguien" borra su archivo mientras está abierto.
cat > /usr/local/bin/log-shipper <<'EOF'
#!/bin/bash
exec 3>>/data/logs/shipper.log
if [ ! -f /var/lib/lab/05-escrito ]; then
  head -c 60M /dev/zero >&3
  touch /var/lib/lab/05-escrito
  rm -f /data/logs/shipper.log
fi
while :; do echo "$(date -Is) enviado" >&3; sleep 30; done
EOF
chmod 0755 /usr/local/bin/log-shipper

cat > /etc/systemd/system/log-shipper.service <<'EOF'
[Unit]
Description=Envío de logs
RequiresMountsFor=/data

[Service]
ExecStart=/usr/local/bin/log-shipper
Restart=always
EOF

systemctl daemon-reload
systemctl start log-shipper.service
sleep 2
df -h /data | tail -1
echo "Escenario ec-05 listo."
