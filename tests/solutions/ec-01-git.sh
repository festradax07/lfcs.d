#!/usr/bin/env bash
# Solución automática de ec-01 (para `lab test`, no para practicar).
set -euo pipefail
cd /opt/lab/01/app
export GIT_AUTHOR_NAME=root GIT_AUTHOR_EMAIL=root@lab.local
export GIT_COMMITTER_NAME=root GIT_COMMITTER_EMAIL=root@lab.local

roto=$(git log --format=%H -G '^workers=0' -- app.conf | tail -1)
git revert --no-edit "$roto" >/dev/null
git tag -a v1.0.1 -m "v1.0.1: workers restaurado"
git switch -q -c hotfix/logging v1.0.1
sed -i 's/^log_level=info$/log_level=debug/' app.conf
git commit -q -am "fix: log_level=debug"
git switch -q main
git clone -q /opt/lab/01/app /srv/app
git log --format=%ae --grep='logging' | tail -1 > /root/respuestas/01-autor
