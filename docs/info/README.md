# Documentación del laboratorio

Documentación técnica de `lfcs.d`: qué hace cada pieza, cómo se conectan y cómo se usa.
El `README.md` de la raíz es la presentación; esto es el manual.

| Archivo | Contenido |
|---|---|
| [README.md](README.md) | Este índice y la guía para correrlo (abajo) |
| [arquitectura.md](arquitectura.md) | Cómo encajan las piezas: host, Vagrant, nodos, runners y escenarios |
| [componentes.md](componentes.md) | Referencia de cada archivo: `Vagrantfile`, `Makefile`, `scripts/lab`, `scripts/lab-vm`, `provision/base.sh`, `lib/lab.sh` |
| [escenarios.md](escenarios.md) | Qué entrena cada escenario y cómo se escribe uno nuevo. **Tiene spoilers** |
| [temario-lfcs.md](temario-lfcs.md) | Dominios oficiales del LFCS y cómo se mapean a las carpetas |
| [estado.md](estado.md) | Estado actual del repo, limitaciones conocidas y pendientes |

---

## Cómo correrlo

### 1. Requisitos en el host

- **Vagrant** (2.3 o más nuevo).
- Un proveedor de virtualización:
  - **libvirt/KVM** con el plugin `vagrant-libvirt` (el camino probado), o
  - **VirtualBox** (sin probar; los discos extra necesitan `VAGRANT_EXPERIMENTAL=disks`).

  La box se elige sola según el proveedor (ver [componentes.md](componentes.md#vagrantfile)).
- **Virtualización anidada** activada en el host, para la competencia de libvirt:
  `cat /sys/module/kvm_intel/parameters/nested` (o `kvm_amd`) tiene que dar `Y`.
- `make` (opcional; todo se puede hacer con `scripts/lab`).
- `rsync` (Vagrant lo usa para copiar el repo a los nodos).
- Para desarrollar escenarios: `shellcheck` y `ruby` (los usa `make lint`), o Docker.
- Recursos: 5 GB de RAM (server 1 GB, ubuntu y alma 2 GB cada uno) y unos 8 GB de disco
  para boxes y VMs. Los discos extra crecen a medida que se usan (hasta 6 GB por nodo).

### 2. Primera vez

Desde la raíz del repo:

```bash
make up
```

Esto hace `vagrant up` de los tres nodos (`server`, `ubuntu` y `alma`), los provisiona y
guarda un snapshot llamado `base` en cada uno. La primera vez tarda porque baja las boxes.

### 3. Ciclo de práctica

```bash
make list                     # escenarios disponibles, agrupados por dominio
make start S=ec-02            # prepara el escenario en ubuntu y muestra el enunciado
vagrant ssh ubuntu            # entrar al nodo y resolver
  sudo lab task ec-02         #   (adentro) volver a leer el enunciado
  sudo lab check ec-02        #   (adentro) verificar
make check S=ec-02            # o verificar desde el host
make reset                    # volver los nodos al snapshot base
```

Para practicar en AlmaLinux, se agrega `NODE=alma` a `start`, `check` y `task`, y se entra
con `vagrant ssh alma`.

Conviene hacer `make reset` entre escenarios. Los `setup.sh` limpian lo suyo, pero un
escenario puede dejar cambios que afecten a otro (servicios, usuarios, montajes).

### 4. Al terminar

```bash
make down                     # apaga los nodos (no borra nada)
vagrant destroy -f            # borra las VMs y sus snapshots; después hace falta make up
```

### Referencia rápida

| Desde el host | Dentro del nodo | Qué hace |
|---|---|---|
| `make up` | — | Crea los nodos, los provisiona y guarda el snapshot `base` |
| `make list` | `sudo lab list` | Lista los escenarios por dominio |
| `make start S=<id> [NODE=alma]` | `sudo lab start <id>` | Corre `setup.sh` y muestra el enunciado |
| `make task S=<id> [NODE=alma]` | `sudo lab task <id>` | Muestra el enunciado |
| `make check S=<id> [NODE=alma]` | `sudo lab check <id>` | Corre `check.sh` |
| `make test [S=<id>] [NODE=alma]` | `sudo lab test <id\|all>` | Prueba escenarios con su solución automática (para desarrollar) |
| `make reset [ONLY=alma]` | — | Restaura el snapshot `base` |
| `make down` | — | `vagrant halt` |
| `make lint` | — | `shellcheck` sobre los scripts y `ruby -c Vagrantfile` |

`<id>` puede ser el nombre completo (`ec-02-servicio`) o cualquier prefijo que identifique
un único escenario (`ec-02`).

### Si algo falla

- **`make start` no ve un cambio que hice en un escenario**: el repo llega a los nodos por
  rsync, no por carpeta compartida. `scripts/lab` hace `vagrant rsync` antes de cada
  comando; si entraste con `vagrant ssh` y ejecutás `sudo lab` adentro, corré
  `vagrant rsync` en el host primero.
- **Edité algo en `/vagrant` dentro del nodo y desapareció**: el próximo rsync lo pisa. Se
  edita en el host.
- **`lab: command not found` en el nodo**: el provisionamiento no corrió. `vagrant provision`
  y después `make up` de nuevo para regenerar el snapshot.
- **`vagrant snapshot` falla con libvirt**: depende de la versión de `vagrant-libvirt`. Ver
  [estado.md](estado.md).
