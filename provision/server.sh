#!/usr/bin/env bash
# Servicios de apoyo del nodo `server` (192.168.56.10). Los escenarios de los nodos de
# práctica los usan como "la infraestructura de la empresa": no se tocan desde ahí.
#
#   NFS     /srv/nfs/compartido y /srv/nfs/homes, exportados a 192.168.56.0/24
#   NBD     export "lab" (256 MB) en el puerto 10809
#   NTP     chrony sirviendo hora a 192.168.56.0/24 (stratum local, sin internet)
#   LDAP    dc=lab,dc=local con usuarios y grupos POSIX
#   HTTP    dos backends en 8081 y 8082 (para reverse proxy y balanceo)
#
# Idempotente: se puede volver a correr con `vagrant provision server`.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

NET=192.168.56.0/24
LDAP_ADMIN_PW=admin123   # laboratorio: está documentado en docs/info/componentes.md
LDAP_USER_PW=lab123

# --- LDAP: preconfigurar slapd antes de instalarlo -------------------------------------
debconf-set-selections <<EOF
slapd slapd/no_configuration boolean false
slapd slapd/domain string lab.local
slapd shared/organization string Laboratorio LFCS
slapd slapd/password1 password $LDAP_ADMIN_PW
slapd slapd/password2 password $LDAP_ADMIN_PW
slapd slapd/purge_database boolean true
slapd slapd/move_old_database boolean true
EOF

apt-get install -y -qq nfs-kernel-server nbd-server chrony slapd ldap-utils >/dev/null

# --- NFS --------------------------------------------------------------------------------
mkdir -p /srv/nfs/compartido /srv/nfs/homes/ana.ldap /srv/nfs/homes/leo.ldap
echo "Archivo servido por NFS desde server." > /srv/nfs/compartido/LEEME.txt
chmod 1777 /srv/nfs/compartido
chown 10001:10000 /srv/nfs/homes/ana.ldap
chown 10002:10000 /srv/nfs/homes/leo.ldap
cat > /etc/exports <<EOF
/srv/nfs/compartido $NET(rw,sync,no_subtree_check)
/srv/nfs/homes      $NET(rw,sync,no_subtree_check)
EOF
exportfs -ra
systemctl enable --now nfs-server >/dev/null

# --- NBD --------------------------------------------------------------------------------
mkdir -p /srv/nbd
[ -f /srv/nbd/lab.img ] || truncate -s 256M /srv/nbd/lab.img
chown nbd:nbd /srv/nbd/lab.img
cat > /etc/nbd-server/config <<'EOF'
[generic]
    user = nbd
    group = nbd
    allowlist = true
[lab]
    exportname = /srv/nbd/lab.img
EOF
systemctl enable nbd-server >/dev/null
systemctl restart nbd-server

# --- NTP --------------------------------------------------------------------------------
cat > /etc/chrony/conf.d/lfcs-server.conf <<EOF
# Sirve hora a la red del laboratorio aunque no haya internet.
allow $NET
local stratum 8
EOF
systemctl enable chrony >/dev/null
systemctl restart chrony

# --- LDAP -------------------------------------------------------------------------------
pw=$(slappasswd -s "$LDAP_USER_PW")
ldapadd -x -c -D cn=admin,dc=lab,dc=local -w "$LDAP_ADMIN_PW" >/dev/null 2>&1 <<EOF || true
dn: ou=people,dc=lab,dc=local
objectClass: organizationalUnit
ou: people

dn: ou=groups,dc=lab,dc=local
objectClass: organizationalUnit
ou: groups

dn: cn=ldapdev,ou=groups,dc=lab,dc=local
objectClass: posixGroup
cn: ldapdev
gidNumber: 10000
memberUid: ana.ldap
memberUid: leo.ldap

dn: uid=ana.ldap,ou=people,dc=lab,dc=local
objectClass: inetOrgPerson
objectClass: posixAccount
objectClass: shadowAccount
uid: ana.ldap
cn: Ana LDAP
sn: LDAP
uidNumber: 10001
gidNumber: 10000
homeDirectory: /home/ana.ldap
loginShell: /bin/bash
userPassword: $pw

dn: uid=leo.ldap,ou=people,dc=lab,dc=local
objectClass: inetOrgPerson
objectClass: posixAccount
objectClass: shadowAccount
uid: leo.ldap
cn: Leo LDAP
sn: LDAP
uidNumber: 10002
gidNumber: 10000
homeDirectory: /home/leo.ldap
loginShell: /bin/bash
userPassword: $pw
EOF

# --- Backends HTTP ----------------------------------------------------------------------
for n in 1 2; do
  mkdir -p "/srv/web/backend$n"
  echo "backend-$n" > "/srv/web/backend$n/index.html"
  cat > "/etc/systemd/system/lab-backend$n.service" <<EOF
[Unit]
Description=Backend HTTP $n del laboratorio
After=network-online.target

[Service]
ExecStart=/usr/bin/python3 -m http.server 808$n --directory /srv/web/backend$n
DynamicUser=yes
Restart=always

[Install]
WantedBy=multi-user.target
EOF
done
systemctl daemon-reload
systemctl enable --now lab-backend1 lab-backend2 >/dev/null

echo "Servicios de server listos: NFS, NBD, NTP, LDAP, HTTP 8081/8082."
