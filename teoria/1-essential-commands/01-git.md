# 01 · Git

**Competencia:** Basic Git Operations · **Escenario:** `ec-01-git`
· **man:** `git(1)`, `git-<subcomando>(1)` (por ejemplo `man git-revert`), `gittutorial(7)`, `gitrevisions(7)`

## Qué te pueden pedir

- Clonar un repositorio (local, por ruta, o remoto por SSH/HTTP) en un directorio dado.
- Hacer commits con un autor determinado.
- Crear ramas, cambiar entre ellas, mergear.
- Crear tags (anotados o livianos) y subirlos.
- Deshacer un cambio **sin reescribir la historia** (`revert`) o descartar cambios locales.
- Encontrar información en la historia: quién cambió qué, cuándo, en qué commit.
- Agregar un remoto, hacer `push` y `pull`.
- Resolver un conflicto de merge.

## Cómo funciona

### Las tres zonas

```
directorio de trabajo  --git add-->  índice (staging)  --git commit-->  repositorio (.git)
        ^                                                                   |
        +------------------ git restore / git switch / git checkout --------+
```

- **Directorio de trabajo**: los archivos que ves y editás.
- **Índice** (*staging area*): lo que va a entrar en el próximo commit. `git add` copia
  ahí el estado actual de un archivo.
- **Repositorio**: la historia, en `.git/`. Cada commit es una foto completa del proyecto
  con un puntero a su commit padre.

### Commits, ramas, HEAD y tags

- Un **commit** se identifica por un hash SHA-1 (`a1b2c3d…`); alcanza con los primeros 7
  caracteres.
- Una **rama** es solo un puntero móvil a un commit. Cuando hacés commit en una rama, el
  puntero avanza.
- **HEAD** es "dónde estás parado": normalmente apunta a una rama. Si apunta directo a un
  commit, estás en *detached HEAD*.
- Un **tag liviano** es un puntero fijo a un commit, sin más datos.
- Un **tag anotado** es un objeto propio en el repositorio, con autor, fecha y mensaje.
  Es el que se usa para releases y el que suelen pedir. `git cat-file -t <tag>` dice `tag`
  si es anotado y `commit` si es liviano.

### Deshacer: revert vs reset

| | `git revert <commit>` | `git reset <commit>` |
|---|---|---|
| Qué hace | Crea un commit **nuevo** que aplica el cambio inverso | Mueve la rama hacia atrás |
| Historia | Se conserva | Se reescribe (los commits "desaparecen" de la rama) |
| Seguro en ramas compartidas | Sí | No: rompe a quien ya tenía esos commits |
| Cuándo | "Deshacé el cambio X dejando registro" | Commits locales que nadie más tiene |

Si la tarea dice "sin reescribir la historia" o "dejando registro", es `revert`.

`reset` tiene tres modos:

| Modo | Rama | Índice | Directorio de trabajo |
|---|---|---|---|
| `--soft` | Se mueve | Se conserva | Se conserva |
| `--mixed` (por defecto) | Se mueve | Se resetea | Se conserva |
| `--hard` | Se mueve | Se resetea | **Se pierde** |

### Remotos

Un **remoto** es otro repositorio con el que sincronizás. `git clone` crea uno llamado
`origin` automáticamente.

- `fetch` trae commits del remoto, pero no toca tus ramas.
- `pull` = `fetch` + `merge` (o `rebase`) en la rama actual.
- `push` sube tus commits. Si el remoto tiene commits que vos no, lo rechaza: primero `pull`.

Un repositorio **bare** (`git init --bare`) no tiene directorio de trabajo: es el formato de
un servidor. Solo se puede hacer `push` a un repositorio bare, o a una rama que no esté
activa en el destino.

## Comandos y archivos

### Configuración

```bash
git config --global user.name "Ana"           # ~/.gitconfig
git config --global user.email ana@lab.local
git config user.email otra@lab.local           # solo este repo: .git/config
git config --list --show-origin                # qué valor viene de qué archivo
git config --global init.defaultBranch main    # rama inicial de git init
```

Niveles, de menor a mayor prioridad: `--system` (`/etc/gitconfig`), `--global`
(`~/.gitconfig`), `--local` (`.git/config`).

Si no hay `user.name` y `user.email`, `git commit` falla. Como root en un nodo limpio no
hay ninguno configurado.

### Empezar

```bash
git init                         # repo nuevo en el directorio actual
git init --bare /srv/git/app.git # repo de "servidor"
git clone /opt/lab/01/app /srv/app            # clonar por ruta
git clone ssh://user@server/srv/git/app.git   # por SSH (también user@server:/ruta)
git clone -b dev <url> <dir>                  # clonar y quedarse en la rama dev
```

### Trabajo diario

```bash
git status                       # qué cambió, qué está en el índice
git diff                         # cambios sin agregar al índice
git diff --staged                # cambios en el índice (lo que va al commit)
git add archivo                  # al índice
git add -A                       # todo (nuevos, modificados y borrados)
git commit -m "mensaje"
git commit -am "mensaje"         # add de los ya trackeados + commit (no incluye nuevos)
git commit --author="Ana <ana@lab.local>" -m "…"   # otro autor en un commit
git rm archivo / git mv a b      # borrar / renombrar con registro en el índice
```

### Ver la historia

```bash
git log --oneline --graph --all          # vista compacta de todas las ramas
git log -p archivo                       # historia de un archivo, con diffs
git log --author=ana                     # por autor
git log --grep=logging                   # por mensaje
git log -S 'workers=0'                   # commits que agregan o quitan ese texto
git log -G '^workers='                   # commits cuyo diff coincide con la regex
git log --format='%h %an <%ae> %s'       # formato a medida (ver PRETTY FORMATS en git-log)
git show <commit>                        # un commit con su diff
git show <commit>:app.conf               # el archivo tal como estaba en ese commit
git blame app.conf                       # quién cambió cada línea por última vez
```

### Deshacer

```bash
git restore archivo                      # descarta cambios del directorio de trabajo
git restore --staged archivo             # saca del índice (no toca el archivo)
git revert <commit>                      # commit inverso (pide mensaje; --no-edit lo evita)
git revert --no-commit A B               # varios reverts en un solo commit
git reset --hard HEAD~1                  # tira el último commit (y los cambios)
git commit --amend                       # rehace el último commit (si no se publicó)
git stash / git stash pop                # guardar cambios a un costado y recuperarlos
```

### Ramas y merge

```bash
git branch                       # ramas locales (-a: también remotas)
git switch rama                  # cambiar de rama (= git checkout rama)
git switch -c nueva              # crear y cambiar
git switch -c hotfix v1.0.1      # crear desde un tag o commit
git merge rama                   # trae rama a la actual
git branch -d rama               # borrar si está mergeada (-D: forzar)
```

**Conflicto**: `git merge` se detiene y marca los archivos así:

```
<<<<<<< HEAD
log_level=info
=======
log_level=debug
>>>>>>> hotfix
```

Editás el archivo para dejar el contenido final (sin los marcadores), `git add archivo` y
`git commit`. Para abortar: `git merge --abort`.

### Tags

```bash
git tag                              # listar
git tag -a v1.0.1 -m "Release 1.0.1" # anotado, en HEAD
git tag -a v1.0.0 <commit> -m "…"    # anotado, en otro commit
git tag v1.0.1-light                 # liviano
git show v1.0.1                      # datos del tag y del commit
git push origin v1.0.1               # los tags NO se suben con un push común
git push --tags                      # todos
```

### Remotos

```bash
git remote -v                        # remotos y sus URLs
git remote add origin <url>
git remote set-url origin <url>
git fetch origin
git pull                             # en la rama actual, desde su upstream
git push -u origin main              # -u: deja configurado el upstream
```

### Cómo referirse a un commit

`man gitrevisions` explica toda la sintaxis. Lo más usado:

| Forma | Significa |
|---|---|
| `HEAD~1`, `HEAD~2` | El padre, el abuelo |
| `main~3` | Tres commits antes de la punta de `main` |
| `v1.0.1^{commit}` | El commit al que apunta un tag anotado |
| `a1b2c3d` | Hash abreviado |

### .gitignore

Un patrón por línea; `*.log`, `build/`, `!importante.log` (excepción). Solo afecta a
archivos **no trackeados**: si ya está en el repo, hay que sacarlo con
`git rm --cached archivo`.

## Ubuntu vs Alma

Git funciona igual en los dos. Versiones en el lab: 2.43 (Ubuntu) y 2.52 (Alma).

- Sin `init.defaultBranch`, `git init` crea `master` y muestra un aviso. Si la tarea pide
  `main`: `git init -b main` o `git branch -m master main`.
- `git switch` y `git restore` existen desde git 2.23. En sistemas muy viejos, `checkout`
  hace las dos cosas.

## Encontrarlo sin internet

- `git help <subcomando>` = `man git-<subcomando>`. `git <subcomando> -h` da el resumen.
- `man gitrevisions`: cómo nombrar commits (`HEAD~2`, `@{upstream}`).
- `man git-log` → `/PRETTY FORMATS`: los `%an`, `%ae`, `%h` de `--format`.
- `man gittutorial` y `man giteveryday`: recorridos cortos con los comandos de cada día.
- Los mensajes de error de git suelen sugerir el comando correcto (`hint:`). Leelos.

## Persistencia

Todo lo que está en `.git/` persiste: commits, ramas, tags, configuración local. Lo que se
puede perder:

- Cambios sin commit, si hacés `reset --hard`, `restore` o `switch -f`.
- Commits "perdidos" tras un `reset`: siguen en `git reflog` un tiempo y se recuperan con
  `git reset --hard <hash>`.
- Tags y ramas que no subiste con `push`: existen solo en tu clon.

## Errores típicos

- **`reset` cuando pedían no reescribir la historia.** Si dice "registrado", "sin perder
  historia" o "compartido", es `revert`.
- **Tag liviano cuando pedían anotado.** Sin `-a` (o `-m`), el tag es liviano.
- **Olvidarse de subir los tags.** `git push` no los sube.
- **Commit con el autor equivocado.** Revisá `git config user.email` antes; como root suele
  no haber ninguno.
- **Clonar en el directorio equivocado.** `git clone <url>` crea un subdirectorio con el
  nombre del repo; si te piden un directorio concreto, pasalo como segundo argumento.
- **Hacer el cambio en la rama equivocada.** `git status` dice en qué rama estás.

## Autoevaluación

<details>
<summary>1. Un commit viejo rompió la configuración. El repo es compartido. ¿Cómo lo deshacés?</summary>

`git log` (o `git log -S`) para encontrar el commit, y `git revert <hash>`. Crea un commit
nuevo con el cambio inverso y no toca la historia.
</details>

<details>
<summary>2. ¿Cómo sabés si <code>v1.0</code> es un tag anotado?</summary>

`git cat-file -t v1.0` devuelve `tag` si es anotado y `commit` si es liviano. También
`git show v1.0`: el anotado muestra `Tagger:` y el mensaje antes del commit.
</details>

<details>
<summary>3. ¿Quién agregó la línea <code>log_level=</code> y en qué commit?</summary>

`git log -S 'log_level' --format='%h %an <%ae> %s'` (el último de la lista es el que la
agregó) o `git blame app.conf`.
</details>

<details>
<summary>4. Hiciste <code>git reset --hard HEAD~2</code> por error. ¿Se puede recuperar?</summary>

Sí: `git reflog` muestra a dónde apuntaba HEAD antes; `git reset --hard <hash>` vuelve ahí.
</details>

<details>
<summary>5. <code>git push</code> dice "rejected (fetch first)". ¿Qué significa?</summary>

El remoto tiene commits que vos no tenés. `git pull` (resolvé conflictos si hay) y después
`git push`.
</details>

<details>
<summary>6. Creaste una rama desde un tag, hiciste un commit y querés volver a main sin perder nada. ¿Qué hacés?</summary>

`git switch main`. El commit queda en la otra rama: las ramas son punteros, cambiar de
rama no borra nada que esté commiteado.
</details>

## Práctica

`make start S=ec-01`
