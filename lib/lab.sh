# shellcheck shell=bash
# Helpers comunes para setup.sh y check.sh. Se cargan con:
#   source /vagrant/lib/lab.sh

LAB_STATE=/var/lib/lab
ANS=/root/respuestas
_pass=0
_fail=0

require_root() {
  if [ "$(id -u)" -ne 0 ]; then
    echo "Este script se corre como root (sudo lab ...)." >&2
    exit 2
  fi
}

prepare() {
  require_root
  mkdir -p "$LAB_STATE" "$ANS"
}

is_debian() { command -v apt-get >/dev/null 2>&1; }

ok()  { printf '  \033[32m✔\033[0m %s\n' "$1"; _pass=$((_pass + 1)); }
bad() { printf '  \033[31m✘\033[0m %s\n' "$1"; _fail=$((_fail + 1)); }

# check "descripción" comando [args...]
# El comando puede ser una función definida en el check.sh.
check() {
  local desc=$1
  shift
  if "$@" >/dev/null 2>&1; then ok "$desc"; else bad "$desc"; fi
}

# Primera línea de /root/respuestas/<archivo>, sin espacios en los extremos.
answer() {
  sed -n '1{s/^[[:space:]]*//;s/[[:space:]]*$//;p;}' "$ANS/$1" 2>/dev/null
}

answer_is() { [ "$(answer "$1")" = "$2" ]; }

# Resetea un servicio creado por un escenario anterior.
purge_unit() {
  local u
  for u in "$@"; do
    systemctl disable --now "$u" >/dev/null 2>&1 || true
    systemctl unmask "$u" >/dev/null 2>&1 || true
    rm -rf "/etc/systemd/system/$u" "/etc/systemd/system/$u.d"
  done
  systemctl daemon-reload
  systemctl reset-failed >/dev/null 2>&1 || true
}

# Lista los escenarios agrupados por dominio. La usan los dos runners (host y nodo).
# list_scenarios <raíz del repo>
list_scenarios() {
  local dom d
  for dom in "$1"/scenarios/*/; do
    printf '\n%s\n' "$(sed -n '1s/^# //p' "$dom/README.md")"
    for d in "$dom"*/; do
      [ -d "$d" ] || continue
      printf '  %-24s %s\n' "$(basename "$d")" "$(sed -n '1s/^# //p' "$d/README.md")"
    done
  done
}

summary() {
  local total=$((_pass + _fail))
  echo
  if [ "$_fail" -eq 0 ]; then
    printf '\033[32mEscenario completo: %d/%d.\033[0m\n' "$_pass" "$total"
    return 0
  fi
  printf '\033[31mPendientes: %d de %d.\033[0m\n' "$_fail" "$total"
  return 1
}
