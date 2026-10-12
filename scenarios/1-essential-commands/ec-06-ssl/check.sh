#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

D=/opt/lab/06
T=/etc/lab/tls

pub_crt() { openssl x509 -in "$1" -noout -pubkey; }
pub_key() { openssl pkey -in "$1" -pubout; }
coincide() { diff -q <(pub_crt "$1") <(pub_key "$2"); }

expira() { answer_is 06-expira "$(openssl x509 -in "$D/server.crt" -noout -enddate | cut -d= -f2)"; }

clave_correcta() {
  local k
  k=$(answer 06-clave)
  [[ $k =~ ^key-[ab]\.pem$ ]] && coincide "$D/server.crt" "$D/$k"
}

clave_nueva() {
  [ -f "$T/lab.key" ] \
    && [ "$(stat -c %a "$T/lab.key")" = 600 ] \
    && [ "$(stat -c %U "$T/lab.key")" = root ] \
    && openssl pkey -in "$T/lab.key" -noout -text | grep -q '2048 bit'
}

cert_par() { [ -f "$T/lab.crt" ] && coincide "$T/lab.crt" "$T/lab.key"; }

cert_autofirmado() {
  local c=$T/lab.crt
  [ -f "$c" ] && [ "$(openssl x509 -in "$c" -noout -subject -nameopt RFC2253 | sed 's/^subject=//')" \
    = "$(openssl x509 -in "$c" -noout -issuer -nameopt RFC2253 | sed 's/^issuer=//')" ]
}

cert_cn() { openssl x509 -in "$T/lab.crt" -noout -subject -nameopt RFC2253 | grep -Eq '(^|=|,)CN=lab\.internal(,|$)'; }

cert_san() {
  local san
  san=$(openssl x509 -in "$T/lab.crt" -noout -ext subjectAltName 2>/dev/null)
  grep -q 'DNS:lab.internal' <<<"$san" && grep -q 'DNS:www.lab.internal' <<<"$san"
}

cert_validez() {
  # Vigente dentro de 364 días y vencido dentro de 366.
  openssl x509 -in "$T/lab.crt" -noout -checkend $((364 * 86400)) >/dev/null \
    && ! openssl x509 -in "$T/lab.crt" -noout -checkend $((366 * 86400)) >/dev/null
}

check "fecha de vencimiento de server.crt" expira
check "clave que corresponde a server.crt" clave_correcta
check "lab.key RSA 2048, dueño root, modo 600" clave_nueva
check "lab.crt corresponde a lab.key" cert_par
check "lab.crt autofirmado" cert_autofirmado
check "CN=lab.internal" cert_cn
check "SAN con lab.internal y www.lab.internal" cert_san
check "validez de 365 días" cert_validez

summary
