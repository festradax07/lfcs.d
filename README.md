# lfcs.d

Laboratorio reproducible para preparar la **LFCS** (Linux Foundation Certified System
Administrator): VMs definidas como código, escenarios que rompen algo a propósito y un
verificador automático para cada uno.

El examen es práctico y sin internet: la única referencia es el sistema (`man`, `apropos`,
`--help`). Por eso acá se entrena igual que se rinde, desde la terminal del nodo.

Cada competencia tiene dos partes: una **guía teórica** en [`teoria/`](teoria/README.md)
(cómo funciona, comandos, diferencias Ubuntu/Alma, cómo encontrarlo en `man`, preguntas de
autoevaluación) y un **escenario práctico** en `scenarios/`.

## Cómo funciona

```
Vagrantfile          3 nodos en 192.168.56.0/24: server (.10), ubuntu 24.04 (.11), alma 9 (.12)
                     ubuntu y alma: 3 discos extra, 2 placas para bonding, virtualización anidada
provision/base.sh    estado base de los tres: man-db, git, openssl, sysstat, lsof, /etc/hosts
provision/server.sh  servicios de apoyo en server: NFS, NBD, NTP, LDAP, backends HTTP
lib/lab.sh           helpers compartidos (check, answer, summary)
scripts/lab          runner del host: up, start, check, reset
scripts/lab-vm       runner dentro del nodo (/usr/local/bin/lab)
tests/solutions/     una solución automática por escenario, para `make test` (spoilers)
scenarios/<dominio>/ una carpeta por dominio del LFCS, con un README de competencias
  <id>/
    README.md        el enunciado, como en el examen
    setup.sh         deja el sistema roto o en el estado inicial
    check.sh         verifica el resultado (exit 0 = completo)
    SOLUCION.md      cómo lo resolví (se escribe después, ver docs/solucion-template.md)
teoria/<dominio>/    guía teórica por competencia + cheatsheet del dominio
docs/info/           documentación técnica del laboratorio (empezar por docs/info/README.md)
```

Los dominios son `1-essential-commands`, `2-operations-deployment`, `3-networking`,
`4-storage` y `5-users-groups`. Cada escenario tiene un **prefijo por dominio** (`ec-`,
`od-`, `net-`, `st-`, `ug-`) y se puede llamar por prefijo único: `ec-02` equivale a
`ec-02-servicio`, sin importar en qué carpeta de dominio esté.

## Uso

Requisitos: Vagrant con libvirt (`vagrant-libvirt`) o VirtualBox. La box se elige sola según
el proveedor. Los tres nodos usan 5 GB de RAM en total.

```bash
make up                       # levanta los nodos y guarda el snapshot "base"
make start S=ec-02            # prepara el escenario en ubuntu y muestra el enunciado
vagrant ssh ubuntu            # a resolverlo desde la terminal
sudo lab check ec-02          # adentro del nodo (o make check S=ec-02 desde el host)
make reset                    # vuelve los nodos al snapshot base
make start S=ec-02 NODE=alma  # el mismo escenario en la otra familia
```

Dentro del nodo, `sudo lab list`, `sudo lab task <id>` (repite el enunciado) y
`sudo lab start <id>` también funcionan.

Las respuestas de texto van en `/root/respuestas/<archivo>`, como pide cada enunciado.

> Los `check.sh` están en `/vagrant` dentro del nodo. Leerlos antes de resolver es hacerse
> trampa a uno mismo.

## Cobertura del temario

Basada en los *Domains & Competencies* oficiales de la Linux Foundation (revisados en
diciembre de 2026). ✅ escenario creado · 📝 resuelto y documentado · ⬜ pendiente

### Essential Commands — 20 %

Teoría completa: [guías](teoria/1-essential-commands/README.md) · [cheatsheet](teoria/1-essential-commands/cheatsheet.md)

| Competencia | Teoría | Escenario | Estado |
|---|---|---|---|
| Documentación del sistema (transversal, no es competencia oficial) | [Documentación](teoria/1-essential-commands/00-documentacion.md) | `ec-00-apropos` | ✅ |
| Basic Git Operations | [Git](teoria/1-essential-commands/01-git.md) | `ec-01-git` | ✅ |
| Create, configure, and troubleshoot services | [Servicios](teoria/1-essential-commands/02-servicios.md) | `ec-02-servicio` | ✅ |
| Monitor and troubleshoot system performance and services | [Rendimiento](teoria/1-essential-commands/03-rendimiento.md) | `ec-03-rendimiento` | ✅ |
| Determine application and service specific constraints | [Restricciones](teoria/1-essential-commands/04-restricciones.md) | `ec-04-restricciones` | ✅ |
| Troubleshoot diskspace issues | [Disco](teoria/1-essential-commands/05-disco.md) | `ec-05-disco` | ✅ |
| Work with SSL certificates | [SSL/TLS](teoria/1-essential-commands/06-ssl.md) | `ec-06-ssl` | ✅ |

### Operations Deployment — 25 %

| Competencia | Escenario | Estado |
|---|---|---|
| Configure kernel parameters, persistent and non-persistent | | ⬜ |
| Diagnose, identify, manage, and troubleshoot processes and services | | ⬜ |
| Manage or schedule jobs for executing commands | | ⬜ |
| Search for, install, validate, and maintain software packages or repositories | | ⬜ |
| Recover from hardware, operating system, or filesystem failures | | ⬜ |
| Manage Virtual Machines (libvirt) | | ⬜ |
| Configure container engines, create and manage containers | | ⬜ |
| Create and enforce MAC using SELinux | | ⬜ |

### Networking — 25 %

| Competencia | Escenario | Estado |
|---|---|---|
| Configure IPv4 and IPv6 networking and hostname resolution | | ⬜ |
| Set and synchronize system time using time servers | | ⬜ |
| Monitor and troubleshoot networking | | ⬜ |
| Configure the OpenSSH server and client | | ⬜ |
| Configure packet filtering, port redirection, and NAT | | ⬜ |
| Configure static routing | | ⬜ |
| Configure bridge and bonding devices | | ⬜ |
| Implement reverse proxies and load balancers | | ⬜ |

### Storage — 20 %

| Competencia | Escenario | Estado |
|---|---|---|
| Configure and manage LVM storage | | ⬜ |
| Manage and configure the virtual file system | | ⬜ |
| Create, manage, and troubleshoot filesystems | | ⬜ |
| Use remote filesystems and network block devices | | ⬜ |
| Configure and manage swap space | | ⬜ |
| Configure filesystem automounters | | ⬜ |
| Monitor storage performance | | ⬜ |

### Users and Groups — 10 %

| Competencia | Escenario | Estado |
|---|---|---|
| Create and manage local user and group accounts | | ⬜ |
| Manage personal and system-wide environment profiles | | ⬜ |
| Configure user resource limits | | ⬜ |
| Configure and manage ACLs | | ⬜ |
| Configure the system to use LDAP user and group accounts | | ⬜ |

## Agregar un escenario

1. `scenarios/<dominio>/<prefijo>-NN-<tema>/` con `README.md`, `setup.sh` y `check.sh`.
   El `README.md` empieza con `# <título>`: esa línea es la que muestra `lab list`.
2. `setup.sh` empieza con `source /vagrant/lib/lab.sh` y `prepare`, y tiene que ser
   **idempotente**: correrlo dos veces deja el mismo estado inicial.
3. `check.sh` usa `check "descripción" <comando o función>` y termina con `summary`.
4. `tests/solutions/<id>.sh` con una solución automática.
5. `make test S=<id>` y `make test S=<id> NODE=alma`: corre el setup dos veces, comprueba que
   el check **falla** sin resolver, aplica la solución y comprueba que el check **pasa**.
6. Actualizar la tabla de cobertura.

`make lint` corre `shellcheck` y valida el `Vagrantfile` (si no están instalados, los usa por
Docker). La CI de GitHub Actions corre `make lint` en cada push.
