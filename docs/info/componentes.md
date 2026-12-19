# Componentes

Referencia de cada archivo de infraestructura. Los escenarios están en
[escenarios.md](escenarios.md).

- [Vagrantfile](#vagrantfile)
- [Makefile](#makefile)
- [scripts/lab (runner del host)](#scriptslab-runner-del-host)
- [scripts/lab-vm (runner del nodo)](#scriptslab-vm-runner-del-nodo)
- [provision/base.sh](#provisionbasesh)
- [provision/server.sh](#provisionserversh)
- [lib/lab.sh](#liblabsh)
- [tests/solutions/](#testssolutions)
- [docs/solucion-template.md](#docssolucion-templatemd)

---

## Vagrantfile

Define los tres nodos del laboratorio.

| Nodo | Box libvirt | Box VirtualBox | IP | RAM / CPU | Rol |
|---|---|---|---|---|---|
| `server` | `cloud-image/ubuntu-24.04` | `bento/ubuntu-24.04` | 192.168.56.10 | 1 GB / 1 | Servicios de apoyo ([provision/server.sh](#provisionserversh)) |
| `ubuntu` (primario) | `cloud-image/ubuntu-24.04` | `bento/ubuntu-24.04` | 192.168.56.11 | 2 GB / 2 | Práctica, familia Debian |
| `alma` | `almalinux/9` | `bento/almalinux-9` | 192.168.56.12 | 2 GB / 2 | Práctica, familia Red Hat (SELinux) |

- **Box según el proveedor**: cada bloque `provider` hace `override.vm.box`. Las `bento/*`
  no publican versión libvirt; las de libvirt son las imágenes oficiales de Canonical y de
  AlmaLinux. Se pueden pisar con `LFCS_UBUNTU_BOX` y `LFCS_ALMA_BOX`.
- **Hostnames**: `<nodo>.lab.local`. `provision/base.sh` agrega los tres a `/etc/hosts`.
- **Primario**: `ubuntu`, así que `vagrant ssh` sin nombre entra ahí.
- **Red principal**: `private_network` en 192.168.56.0/24 (host-only). Los nodos se ven entre
  sí y desde el host.
- **Solo en los nodos de práctica** (`ubuntu`, `alma`):
  - **3 discos vacíos de 2 GB** (`/dev/vdb`, `/dev/vdc`, `/dev/vdd` en libvirt), en qcow2
    *sparse*: ocupan en el host solo lo que se escribe. Para LVM, swap y filesystems.
  - **2 placas de red sin configurar** en la red aislada `lfcs-aux` (192.168.57.0/24, sin
    DHCP ni salida). `auto_config: false`: el nodo las ve pero no tienen IP. La IP del
    `Vagrantfile` solo define la red del lado del host. Para bonding y bridges. En Ubuntu
    quedan `DOWN` (`ens10`, `ens11`); en Alma (`eth2`, `eth3`) `base.sh` le dice a
    NetworkManager que no les cree conexión automática.
  - **Virtualización anidada** (`nested` + `host-passthrough`), para practicar libvirt
    dentro del nodo. El host tiene que tener `kvm_intel`/`kvm_amd` con `nested=Y`.
- **Sincronización**: la raíz del repo se copia a `/vagrant` con `rsync`, excluyendo `.git/`
  y `.vagrant/`. No es bidireccional.
- **Provisionamiento**: `provision/base.sh` en los tres nodos y `provision/server.sh` solo en
  `server`. Corren en el primer `vagrant up` (o con `vagrant provision`).

### VirtualBox

Funciona, pero no se probó en esta revisión. Los discos extra usan `vm.disk`, que en Vagrant
todavía es experimental: hay que exportar `VAGRANT_EXPERIMENTAL=disks` antes de `make up`.
Sin esa variable los nodos arrancan sin discos extra. Los nombres de dispositivo serán
`sdb`, `sdc`, `sdd`.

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
| `make test [S=…] [NODE=…]` | `scripts/lab test S NODE` | Prueba un escenario (o todos, sin `S`) con su solución automática |
| `make lint` | — | `shellcheck -x` sobre todos los scripts y `ruby -c Vagrantfile` |

`SHELL_SCRIPTS` junta todos los `*.sh` de `lib/`, `provision/`, `scenarios/` y `tests/`
(recursivo) más todo lo que haya en `scripts/`. Si `shellcheck` o `ruby` no están en el host,
`make lint` los corre por Docker (`koalaman/shellcheck:stable`, `ruby:3-alpine`).
`.shellcheckrc` define `source-path=SCRIPTDIR` para que las directivas `# shellcheck source=`
se lean relativas a cada script.

---

## scripts/lab (runner del host)

Se ejecuta desde cualquier directorio: lo primero que hace es `cd` a la raíz del repo.

```
scripts/lab up                      levanta los nodos y guarda el snapshot base
scripts/lab start <esc> [nodo]      prepara el escenario (nodo por defecto: ubuntu)
scripts/lab check <esc> [nodo]      verifica la solución
scripts/lab task <esc> [nodo]       vuelve a mostrar el enunciado
scripts/lab test <esc|all> [nodo]   prueba el escenario con su solución automática
scripts/lab reset [nodo...]         vuelve al snapshot base (todos si no se indica)
scripts/lab list
```

| Comando | Implementación |
|---|---|
| `up` | `vagrant up` y después `vagrant snapshot save -f <nodo> base` para los tres nodos. El `-f` pisa un snapshot `base` anterior. |
| `list` | `list_scenarios` de `lib/lab.sh`. Corre en el host, no necesita VMs. |
| `start`, `check`, `task`, `test` | `in_node`: `vagrant rsync <nodo>` y después `vagrant ssh <nodo> -c "sudo lab <cmd> <esc>"`. |
| `reset` | `vagrant snapshot restore --no-provision <nodo> base` para los nodos indicados o para todos. |

Sin argumentos o con un comando desconocido, imprime la ayuda (el comentario del principio
del script) y sale con código 2.

---

## scripts/lab-vm (runner del nodo)

Instalado por `provision/base.sh` como `/usr/local/bin/lab` y `/usr/bin/lab` (symlinks). Trabaja sobre
`ROOT=/vagrant`. Se usa con `sudo`, porque los `setup.sh` y `check.sh` exigen root.

```
sudo lab list
sudo lab start <escenario>    corre setup.sh y muestra el README
sudo lab task  <escenario>    muestra el README
sudo lab check <escenario>    corre check.sh
sudo lab test  <escenario|all> prueba con la solución automática
```

**`test`** es para quien desarrolla escenarios, no para practicar. Por cada escenario:

1. Corre `setup.sh` **dos veces**: si la segunda falla, no es idempotente.
2. Corre `check.sh` y espera que **falle**: si pasa sin hacer nada, el escenario no evalúa.
3. Corre `tests/solutions/<id>.sh`.
4. Corre `check.sh` y muestra el resultado, que tiene que ser completo.

Con `all` prueba todos y termina con un resumen; el código de salida es 1 si alguno falló.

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

1. **Paquetes comunes**: `man-db git openssl lsof sysstat psmisc tree curl python3 rsync`.
2. **En Ubuntu** (detectado por `apt-get`):
   - Si la imagen está minimizada (existe `/etc/dpkg/dpkg.cfg.d/excludes`), corre
     `unminimize` para recuperar las páginas de `man`. Sin esto, `man` no sirve.
   - Instala además `manpages` y `manpages-dev`.
3. **En Alma**: instala además `man-pages` con `dnf`.
4. Regenera el índice de `apropos`/`whatis` con `mandb`.
5. Agrega `server`, `ubuntu` y `alma` (con y sin `.lab.local`) a `/etc/hosts`, marcados
   con `# lfcs-lab` para poder reemplazarlos sin duplicar.
6. Si hay NetworkManager (Alma): busca las placas sin IPv4 (las de bonding), borra la
   conexión DHCP automática que NM les crea y escribe
   `/etc/NetworkManager/conf.d/90-lfcs-aux.conf` con `no-auto-default` para esas placas.
   Así se configuran desde cero en el escenario.
7. Crea `/var/lib/lab` y `/root/respuestas`.
8. Crea los symlinks `/usr/local/bin/lab` y `/usr/bin/lab → /vagrant/scripts/lab-vm`. El
   segundo hace falta en Alma: el `secure_path` de `sudo` en la familia Red Hat no incluye
   `/usr/local/bin`, y `sudo lab` no encontraría el comando.

La idea es instalar lo mínimo: lo que un escenario necesite de más lo instala su `setup.sh`.
Si se agrega algo acá, hay que volver a provisionar y regenerar el snapshot:

```bash
vagrant provision && make up
```

---

## provision/server.sh

Solo en `server`. Monta la "infraestructura de la empresa" que usan los escenarios de los
nodos de práctica. Es idempotente: `vagrant provision server` lo vuelve a aplicar.

| Servicio | Detalle | Lo usarán escenarios de |
|---|---|---|
| NFS | `/srv/nfs/compartido` (modo 1777) y `/srv/nfs/homes/{ana,leo}.ldap`, exportados `rw` a 192.168.56.0/24 | Storage: remote filesystems, automounters |
| NBD | export `lab` (archivo de 256 MB) en el puerto 10809 | Storage: network block devices |
| NTP | `chrony` con `allow 192.168.56.0/24` y `local stratum 8` (sirve hora sin internet) | Networking: time servers |
| LDAP | `slapd`, base `dc=lab,dc=local`, admin `cn=admin,dc=lab,dc=local` / `admin123` | Users and Groups: LDAP |
| HTTP | `lab-backend1` (8081) y `lab-backend2` (8082) responden `backend-1` / `backend-2` | Networking: reverse proxies y balanceo |

Datos de LDAP:

| Entrada | Detalle |
|---|---|
| `ou=people`, `ou=groups` | Unidades organizativas |
| `uid=ana.ldap` | UID 10001, home `/home/ana.ldap`, contraseña `lab123` |
| `uid=leo.ldap` | UID 10002, home `/home/leo.ldap`, contraseña `lab123` |
| `cn=ldapdev` | Grupo POSIX, GID 10000, miembros `ana.ldap` y `leo.ldap` |

Las contraseñas están en texto plano en el script a propósito: es un laboratorio aislado.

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
| `list_scenarios <raíz>` | runners | Lista los escenarios agrupados por dominio (primera línea de cada `README.md`). La usan `scripts/lab` y `scripts/lab-vm` |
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

## tests/solutions/

Una solución automática por escenario: `tests/solutions/<id completo>.sh` (por ejemplo
`ec-02-servicio.sh`). La usa `lab test`. **Son spoilers**: resuelven el escenario de punta a
punta.

Reglas:

- `set -euo pipefail`: si un paso falla, la prueba falla.
- Resuelve igual en Ubuntu y en Alma (o usa `is_debian` si hace falta).
- Cuando se puede, descubre lo que hay que arreglar en vez de suponerlo (por ejemplo,
  `ec-04` busca quién ocupa el puerto con `ss`), así la prueba también detecta si el
  `setup.sh` dejó de romper lo que debía.

No reemplazan a `SOLUCION.md`: esas las escribe quien estudia, con su razonamiento.

---

## docs/solucion-template.md

Plantilla para documentar una solución propia. Cuando un `check` pasa, se copia a
`scenarios/<dominio>/<id>/SOLUCION.md` y se completa: diagnóstico, comandos, qué se buscó en
`man`, cómo se comprobó la persistencia y diferencias entre Ubuntu y Alma. En el README
raíz, el estado del escenario pasa de ✅ a 📝.
