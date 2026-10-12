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
  - **VirtualBox** (el camino por defecto, sin configuración extra), o
  - **libvirt/KVM** con el plugin `vagrant-libvirt`. En ese caso hay que usar boxes que
    tengan versión libvirt (ver [componentes.md](componentes.md#vagrantfile)).
- `make` (opcional; todo se puede hacer con `scripts/lab`).
- `rsync` (Vagrant lo usa para copiar el repo a los nodos).
- Para desarrollar escenarios: `shellcheck` y `ruby` (los usa `make lint`).
- Recursos: dos VMs de 1 GB de RAM y 1 CPU cada una.

### 2. Primera vez

Desde la raíz del repo:

```bash
make up
```

Esto hace `vagrant up` de los dos nodos (`ubuntu` y `alma`), corre `provision/base.sh` en
cada uno y guarda un snapshot llamado `base`. La primera vez tarda porque baja las boxes.

### 3. Ciclo de práctica

```bash
make list                     # escenarios disponibles, agrupados por dominio
make start S=ec-02            # prepara el escenario en ubuntu y muestra el enunciado
vagrant ssh ubuntu            # entrar al nodo y resolver
  sudo lab task ec-02         #   (adentro) volver a leer el enunciado
  sudo lab check ec-02        #   (adentro) verificar
make check S=ec-02            # o verificar desde el host
make reset                    # volver los dos nodos al snapshot base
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
