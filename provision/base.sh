#!/usr/bin/env bash
# Estado base de cada nodo. Lo mínimo para que los escenarios corran;
# el resto se instala dentro de cada escenario si hace falta.
set -euo pipefail

PKGS_COMMON=(man-db git openssl lsof sysstat psmisc tree curl python3)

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

mkdir -p /var/lib/lab /root/respuestas
ln -sf /vagrant/scripts/lab-vm /usr/local/bin/lab

echo "Nodo $(hostname) listo. Escenarios: sudo lab list"
