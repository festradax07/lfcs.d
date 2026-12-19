#!/usr/bin/env bash
# Estado base de cada nodo. Lo mínimo para que los escenarios corran;
# el resto se instala dentro de cada escenario si hace falta.
set -euo pipefail

PKGS_COMMON=(man-db git openssl lsof sysstat psmisc tree curl python3 rsync)

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  # Las imágenes minimizadas de Ubuntu no traen las páginas de man.
  if [ -f /etc/dpkg/dpkg.cfg.d/excludes ] && command -v unminimize >/dev/null 2>&1; then
    yes | unminimize >/dev/null 2>&1 || true
  fi
  apt-get update -qq
  apt-get install -y -qq "${PKGS_COMMON[@]}" manpages manpages-dev >/dev/null
else
  dnf install -y -q "${PKGS_COMMON[@]}" man-pages >/dev/null
fi

# Índice de apropos/whatis.
mandb -q || true

# Los nodos se conocen por nombre, sin depender de un DNS.
sed -i '/# lfcs-lab$/d' /etc/hosts
cat >> /etc/hosts <<'EOF'
192.168.56.10 server.lab.local server # lfcs-lab
192.168.56.11 ubuntu.lab.local ubuntu # lfcs-lab
192.168.56.12 alma.lab.local alma # lfcs-lab
EOF

# Placas extra (bonding/bridge): llegan sin IPv4. NetworkManager (Alma) les crea solo una
# conexión DHCP "Wired connection N"; se borra y se le pide que no la vuelva a crear, para
# que el alumno arme la configuración desde cero. En Ubuntu (networkd) ya quedan DOWN.
if command -v nmcli >/dev/null 2>&1; then
  aux=()
  for dev in /sys/class/net/*; do
    i=${dev##*/}
    [ "$i" = lo ] && continue
    [ -n "$(ip -4 -o addr show dev "$i")" ] || aux+=("$i")
  done
  if [ ${#aux[@]} -gt 0 ]; then
    spec=$(printf 'interface-name:%s,' "${aux[@]}")
    printf '[main]\nno-auto-default=%s\n' "${spec%,}" > /etc/NetworkManager/conf.d/90-lfcs-aux.conf
    for i in "${aux[@]}"; do
      nmcli -t -f UUID,DEVICE con show | awk -F: -v d="$i" '$2 == d {print $1}' \
        | xargs -r nmcli con delete >/dev/null
    done
    systemctl reload NetworkManager
  fi
fi

mkdir -p /var/lib/lab /root/respuestas
ln -sf /vagrant/scripts/lab-vm /usr/local/bin/lab
# En la familia Red Hat, el secure_path de sudo no incluye /usr/local/bin: sin este
# segundo enlace, `sudo lab` no encuentra el comando en alma.
ln -sf /vagrant/scripts/lab-vm /usr/bin/lab

echo "Nodo $(hostname) listo. Escenarios: sudo lab list"
