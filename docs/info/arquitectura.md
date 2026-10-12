# Arquitectura

El laboratorio tiene tres capas: el **host** (tu máquina), los **nodos** (dos VMs creadas
por Vagrant) y los **escenarios** (scripts que se ejecutan dentro de un nodo). Todo lo que
corre en un nodo sale de este repo, copiado a `/vagrant`.

```
HOST (tu máquina)                                 NODO (ubuntu 192.168.56.11 / alma 192.168.56.12)
─────────────────                                 ─────────────────────────────────────────────
make <objetivo>
  └─ scripts/lab <cmd>
       ├─ up    → vagrant up ─────────────────────▶ provision/base.sh  (solo la primera vez)
       │          vagrant snapshot save base           ├─ instala man-db, git, openssl, sysstat...
       │                                               └─ ln -s /vagrant/scripts/lab-vm /usr/local/bin/lab
       │
       ├─ start/check/task
       │    ├─ vagrant rsync <nodo> ──────────────▶ /vagrant  (copia del repo)
       │    └─ vagrant ssh <nodo> -c "sudo lab …" ▶ lab  (= scripts/lab-vm)
       │                                               ├─ resuelve "ec-02" → scenarios/1-essential-commands/ec-02-servicio
       │                                               ├─ start → bash setup.sh ; cat README.md
       │                                               ├─ task  → cat README.md
       │                                               └─ check → bash check.sh
       │                                                             └─ source /vagrant/lib/lab.sh
       │
       └─ reset → vagrant snapshot restore base
```

## Las piezas

| Pieza | Dónde corre | Rol |
|---|---|---|
| `Makefile` | host | Atajos con nombres cortos (`make start S=ec-02`). Solo llama a `scripts/lab`. |
| `scripts/lab` | host | Runner del host: maneja las VMs y le pasa los escenarios al nodo. |
| `Vagrantfile` | host | Define los dos nodos, la red, la sincronización y el provisionamiento. |
| `provision/base.sh` | nodo | Deja el nodo en el estado base e instala el comando `lab`. |
| `scripts/lab-vm` | nodo | Runner del nodo, instalado como `/usr/local/bin/lab`. |
| `lib/lab.sh` | nodo | Funciones compartidas por todos los `setup.sh` y `check.sh`. |
| `scenarios/<dominio>/<id>/` | nodo | Enunciado (`README.md`), preparación (`setup.sh`) y verificación (`check.sh`). |

El detalle de cada archivo está en [componentes.md](componentes.md).

## Decisiones de diseño

**Dos distribuciones.** El LFCS es independiente de la distribución desde 2023, así que cada
escenario tiene que poder resolverse en Ubuntu (familia Debian, `apt`) y en AlmaLinux
(familia Red Hat, `dnf`, SELinux). Los scripts usan `is_debian` cuando hay diferencias.

**Snapshots en vez de reprovisionar.** `make up` guarda un snapshot `base` justo después del
provisionamiento. `make reset` vuelve ahí en segundos, así que cada escenario arranca de un
sistema limpio aunque el anterior haya dejado cosas rotas.

**rsync en vez de carpeta compartida.** `rsync` funciona igual con VirtualBox y con libvirt
y no necesita Guest Additions. La contra: los cambios del host no aparecen en el nodo hasta
el próximo `vagrant rsync`. `scripts/lab` lo hace solo antes de `start`, `check` y `task`.

**Todo pasa por `sudo lab`.** El runner del host no ejecuta nada por su cuenta en el nodo:
llama al mismo `lab` que usarías adentro. Por eso `make check S=ec-02` y
`sudo lab check ec-02` dan exactamente el mismo resultado.

**El enunciado imita al examen.** Cada `README.md` de escenario describe el estado final que
se pide, no los comandos. Las respuestas de texto van a `/root/respuestas/<archivo>` y el
`check.sh` las compara.

**Verificación por estado, no por comandos.** `check.sh` no revisa qué comandos usaste;
revisa el estado resultante del sistema (unidades activas, archivos, permisos, procesos).
Cualquier solución correcta pasa.

## Estado dentro de un nodo

| Ruta | Qué es |
|---|---|
| `/vagrant` | Copia del repo (solo lectura en la práctica: se pisa con cada rsync) |
| `/usr/local/bin/lab` | Symlink a `/vagrant/scripts/lab-vm` |
| `/root/respuestas/` | Donde van las respuestas de texto que piden los enunciados |
| `/var/lib/lab/` | Estado interno de los escenarios (hashes, marcas, imágenes de disco) |
| `/opt/lab/NN/` | Archivos de trabajo de algunos escenarios |
