#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

R=/opt/lab/01/app
g() { git -C "$R" "$@"; }

historia_intacta() {
  # El HEAD original sigue siendo ancestro de main: no se reescribió nada.
  g merge-base --is-ancestor "$(cat "$LAB_STATE/01-head-original")" main
}

revertido() {
  g show main:app.conf | grep -qx 'workers=4' \
    && g log main --format=%s | grep -q '^Revert "chore: ajustar workers"'
}

tag_anotado() {
  [ "$(g cat-file -t v1.0.1)" = tag ] \
    && [ "$(g rev-parse 'v1.0.1^{commit}')" = "$(g merge-base main v1.0.1)" ] \
    && g show 'v1.0.1:app.conf' | grep -qx 'workers=4'
}

rama_hotfix() {
  g rev-parse --verify -q refs/heads/hotfix/logging \
    && g merge-base --is-ancestor v1.0.1 hotfix/logging \
    && g show hotfix/logging:app.conf | grep -qx 'log_level=debug' \
    && g show main:app.conf | grep -qx 'log_level=info'
}

clon() {
  [ -d /srv/app/.git ] \
    && [ "$(git -C /srv/app remote get-url origin)" = "$R" ] \
    && [ -f /srv/app/app.conf ]
}

check "historia original intacta (sin reset ni rebase)" historia_intacta
check "commit roto revertido con git revert" revertido
check "tag anotado v1.0.1 sobre la corrección" tag_anotado
check "rama hotfix/logging desde v1.0.1 con log_level=debug" rama_hotfix
check "clon en /srv/app con origin al repo original" clon
check "email del autor del commit de logging" answer_is 01-autor ana.logs@lab.local

summary
