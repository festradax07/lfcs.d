#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare
set -e

R=/opt/lab/01/app
rm -rf /opt/lab/01 /srv/app "$ANS"/01-*
mkdir -p "$R"
cd "$R"

git init -q -b main
git config user.name "lab"
git config user.email "lab@lab.local"

commit() {  # commit "<autor> <email>" "<mensaje>"
  local nombre=${1% *} email=${1##* }
  git add -A
  GIT_AUTHOR_NAME=$nombre GIT_AUTHOR_EMAIL=$email \
    GIT_COMMITTER_NAME=$nombre GIT_COMMITTER_EMAIL=$email \
    git commit -q -m "$2"
}

printf 'port=8080\nworkers=4\n' > app.conf
commit "Juaco juaco@lab.local" "init: configuración base"

printf 'log_level=info\n' >> app.conf
commit "Ana ana.logs@lab.local" "feat: agregar logging"

sed -i 's/^workers=4$/workers=0/' app.conf
commit "Leo leo@lab.local" "chore: ajustar workers"

printf '# app\nServicio de ejemplo del laboratorio.\n' > README.md
commit "Mia mia@lab.local" "docs: agregar README"

git rev-parse HEAD > "$LAB_STATE/01-head-original"
echo "Escenario ec-01 listo."
