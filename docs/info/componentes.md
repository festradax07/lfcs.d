# Componentes

Referencia de cada archivo de infraestructura. Los escenarios están en
[escenarios.md](escenarios.md).

- [Vagrantfile](#vagrantfile)
- [Makefile](#makefile)
- [scripts/lab (runner del host)](#scriptslab-runner-del-host)
- [scripts/lab-vm (runner del nodo)](#scriptslab-vm-runner-del-nodo)
- [provision/base.sh](#provisionbasesh)
- [lib/lab.sh](#liblabsh)
- [docs/solucion-template.md](#docssolucion-templatemd)

---

## Vagrantfile

Define los dos nodos del laboratorio.

| Nodo | Box por defecto | IP privada | Hostname |
|---|---|---|---|
| `ubuntu` (primario) | `bento/ubuntu-24.04` | 192.168.56.11 | `ubuntu` |
| `alma` | `bento/almalinux-9` | 192.168.56.12 | `alma` |

- **Primario**: `ubuntu` está marcado `primary`, así que `vagrant ssh` sin nombre entra ahí.
- **Recursos**: 1024 MB de RAM y 1 CPU por nodo, tanto en VirtualBox (`vb.name` =
  `lfcs-<nodo>`) como en libvirt.
- **Red**: `private_network` en 192.168.56.0/24 (host-only). Los nodos se ven entre sí y
  desde el host; esto sirve para los futuros escenarios de Networking (SSH, NFS, proxies).
- **Sincronización**: la raíz del repo se copia a `/vagrant` con `rsync`, excluyendo `.git/`
  y `.vagrant/`. No es bidireccional.
- **Provisionamiento**: `provision/base.sh` como script de shell. Corre solo en el primer
  `vagrant up` (o con `vagrant provision`).

### Cambiar las boxes

Las boxes se pueden reemplazar sin tocar el archivo:

```bash
LFCS_UBUNTU_BOX=generic/ubuntu2404 LFCS_ALMA_BOX=generic/alma9 vagrant up
```

Esto hace falta con libvirt si las boxes `bento/*` no tienen versión para ese proveedor.
Las variables tienen que estar definidas en **cada** comando `vagrant` que toque los nodos
(o exportadas en la sesión), no solo en el `up`.

> El `Vagrantfile` tiene permisos de solo lectura (`-r--r--r--`) en el working tree. Para
> editarlo hay que darle permiso de escritura primero.

---

## Makefile

Atajos sobre `scripts/lab`. Variables:

| Variable | Por defecto | Uso |
|---|---|---|
| `S` | — | Escenario (`ec-02` o `ec-02-servicio`). Obligatoria en `start`, `check`, `task`. |
| `NODE` | `ubuntu` | Nodo donde correr el escenario. |
| `ONLY` | vacío (ambos) | Nodo a restaurar en `reset`. |

| Objetivo | Equivale a | Qué hace |
|---|---|---|
| `make up` | `scripts/lab up` | Levanta los nodos y guarda el snapshot `base` |
| `make down` | `vagrant halt` | Apaga los nodos |
| `make reset [ONLY=alma]` | `scripts/lab reset [alma]` | Restaura el snapshot `base` |
| `make list` | `scripts/lab list` | Lista los escenarios agrupados por dominio |
| `make start S=… [NODE=…]` | `scripts/lab start S NODE` | Prepara el escenario y muestra el enunciado |
| `make task S=… [NODE=…]` | `scripts/lab task S NODE` | Muestra el enunciado |
| `make check S=… [NODE=…]` | `scripts/lab check S NODE` | Verifica la solución |
| `make lint` | — | `shellcheck -x` sobre todos los scripts y `ruby -c Vagrantfile` |

`SHELL_SCRIPTS` junta todos los `*.sh` de `lib/`, `provision/` y `scenarios/` (recursivo, así
que incluye las carpetas de dominio) más todo lo que haya en `scripts/`.

---

## scripts/lab (runner del host)

Se ejecuta desde cualquier directorio: lo primero que hace es `cd` a la raíz del repo.

```
scripts/lab up                      levanta los nodos y guarda el snapshot base
scripts/lab start <esc> [nodo]      prepara el escenario (nodo por defecto: ubuntu)
scripts/lab check <esc> [nodo]      verifica la solución
scripts/lab task <esc> [nodo]       vuelve a mostrar el enunciado
scripts/lab reset [nodo]            vuelve al snapshot base (todos si no se indica)
scripts/lab list
```

| Comando | Implementación |
|---|---|
| `up` | `vagrant up` y después `vagrant snapshot save -f <nodo> base` para cada nodo. El `-f` pisa un snapshot `base` anterior. |
| `list` | Recorre `scenarios/*/` (dominios) y dentro de cada uno sus escenarios; imprime la primera línea de cada `README.md` sin el `# `. Corre en el host, no necesita VMs. |
| `start`, `check`, `task` | `in_node`: `vagrant rsync <nodo>` y después `vagrant ssh <nodo> -c "sudo lab <cmd> <esc>"`. |
| `reset` | `vagrant snapshot restore --no-provision <nodo> base` para los nodos indicados o para todos. |

Sin argumentos o con un comando desconocido, imprime la ayuda (las líneas 2–10 del propio
script) y sale con código 2.

---

## scripts/lab-vm (runner del nodo)

Instalado por `provision/base.sh` como `/usr/local/bin/lab` (symlink). Trabaja sobre
`ROOT=/vagrant`. Se usa con `sudo`, porque los `setup.sh` y `check.sh` exigen root.

```
sudo lab list
sudo lab start <escenario>    corre setup.sh y muestra el README
sudo lab task  <escenario>    muestra el README
sudo lab check <escenario>    corre check.sh
```

**Resolución de nombres** (`resolve`): busca directorios en
`/vagrant/scenarios/<dominio>/<escenario>` (profundidad exacta 2) cuyo nombre empiece con
lo que escribiste.

- Una coincidencia → la usa.
- Ninguna → `No existe el escenario '…'`, código 2.
- Varias → `'…' es ambiguo: …` con la lista, código 2.

Por eso los prefijos de los escenarios (`ec-`, `od-`, `net-`, `st-`, `ug-`) tienen que ser
únicos en todo el repo, no solo dentro de su dominio.

El código de salida de `check` es el de `check.sh`: 0 si todo pasa, 1 si queda algo pendiente.

---

## provision/base.sh

Deja cada nodo en el estado base. Corre como root con `set -euo pipefail`.

1. **Paquetes comunes**: `man-db git openssl lsof sysstat psmisc tree curl python3`.
2. **En Ubuntu** (detectado por `apt-get`):
   - Si la imagen está minimizada (existe `/etc/dpkg/dpkg.cfg.d/excludes`), corre
     `unminimize` para recuperar las páginas de `man`. Sin esto, `man` no sirve.
   - Instala además `manpages` y `manpages-dev`.
3. **En Alma**: instala además `man-pages` con `dnf`.
4. Regenera el índice de `apropos`/`whatis` con `mandb`.
5. Crea `/var/lib/lab` y `/root/respuestas`.
6. Crea el symlink `/usr/local/bin/lab → /vagrant/scripts/lab-vm`.

La idea es instalar lo mínimo: lo que un escenario necesite de más lo instala su `setup.sh`.
Si se agrega algo acá, hay que volver a provisionar y regenerar el snapshot:

```bash
vagrant provision && make up
```

---

## lib/lab.sh

Biblioteca que cargan todos los `setup.sh` y `check.sh` con `source /vagrant/lib/lab.sh`.

### Variables

| Variable | Valor | Uso |
|---|---|---|
| `LAB_STATE` | `/var/lib/lab` | Estado interno que el `setup.sh` guarda para el `check.sh` (hashes, HEAD original, imágenes) |
| `ANS` | `/root/respuestas` | Carpeta de respuestas del alumno |

### Funciones

| Función | Uso | Qué hace |
|---|---|---|
| `require_root` | primera línea de `check.sh` | Sale con código 2 si no se corre como root |
| `prepare` | primera línea de `setup.sh` | `require_root` + crea `LAB_STATE` y `ANS` |
| `is_debian` | `if is_debian; then …` | Verdadero si existe `apt-get` (Ubuntu); falso en Alma |
| `check "desc" cmd [args…]` | `check.sh` | Ejecuta `cmd` en silencio; imprime ✔ o ✘ con la descripción y cuenta el resultado. `cmd` suele ser una función del propio `check.sh` |
| `answer <archivo>` | `check.sh` | Primera línea de `/root/respuestas/<archivo>`, sin espacios en los extremos |
| `answer_is <archivo> <valor>` | `check answer_is …` | Verdadero si la respuesta es exactamente `<valor>` |
| `purge_unit <unidad>…` | `setup.sh` | Deshabilita, detiene, desenmascara y borra una unidad systemd (y su `.d/`), luego `daemon-reload`. Hace que el `setup.sh` sea idempotente |
| `summary` | última línea de `check.sh` | Imprime `Escenario completo: N/N` (código 0) o `Pendientes: X de N` (código 1) |
| `ok`, `bad` | interno | Imprimen y cuentan; los usa `check` |

### Contrato de un `check.sh`

```bash
#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
require_root

algo_ok() { …; }                 # una función por verificación compuesta

check "descripción visible" algo_ok
check "respuesta correcta" answer_is NN-nombre valor-esperado

summary                          # define el código de salida
```

El comentario `# shellcheck source=` es relativo al script y solo sirve para `make lint`; en
el nodo se usa la ruta absoluta `/vagrant/lib/lab.sh`.

---

## docs/solucion-template.md

Plantilla para documentar una solución propia. Cuando un `check` pasa, se copia a
`scenarios/<dominio>/<id>/SOLUCION.md` y se completa: diagnóstico, comandos, qué se buscó en
`man`, cómo se comprobó la persistencia y diferencias entre Ubuntu y Alma. En el README
raíz, el estado del escenario pasa de ✅ a 📝.
