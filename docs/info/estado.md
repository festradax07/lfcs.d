# Estado del repo

Revisión del 19 de diciembre de 2026 (fases 0 y 1 del plan, y teoría de Essential Commands).

## Lo que hay

- **Teoría de Essential Commands completa** en `teoria/1-essential-commands/`: una guía por
  competencia (7, incluida la de documentación), un índice con orden de estudio y un
  cheatsheet del dominio. Cada dato que depende de la distribución y cada ejemplo de
  OpenSSL se comprobó en los nodos ubuntu y alma.

- **Tres nodos** sobre libvirt, probados: `server` (servicios de apoyo), `ubuntu` 24.04 y
  `alma` 9. Los nodos de práctica tienen 3 discos extra, 2 placas para bonding y
  virtualización anidada.
- **`server`** con NFS, NBD, NTP (chrony), LDAP (slapd) y dos backends HTTP, verificados
  desde los nodos de práctica.
- **7 escenarios** de Essential Commands (`ec-00` a `ec-06`), con solución automática en
  `tests/solutions/`.
- **`make test`**: prueba cada escenario de punta a punta (idempotencia del setup, check
  que falla antes y pasa después).
- **`make lint`** pasa limpio (por Docker si no hay `shellcheck`/`ruby`) y corre en CI
  (`.github/workflows/lint.yml`).

Cobertura del temario: 6 de 34 competencias oficiales (todo Essential Commands, 20 % del
examen). El temario oficial se revisó el 19/12/2026 contra la página de la Linux
Foundation (modificada el 25/11/2026): sin cambios respecto de `temario-lfcs.md`.

## Resultado de las pruebas

`make test` con los 7 escenarios: **7/7 en ubuntu y 7/7 en alma**. Snapshots `base`
guardados y `make reset` probado en libvirt.

## Cambios de esta revisión

**Infraestructura**

- `Vagrantfile`: nodo `server`; discos, placas y virtualización anidada en los nodos de
  práctica; 2 GB y 2 CPU; box según el proveedor (`cloud-image/ubuntu-24.04` y
  `almalinux/9` en libvirt, porque las `bento/*` no publican versión libvirt).
- `provision/server.sh` nuevo.
- `provision/base.sh`: `/etc/hosts` con los tres nodos; `rsync`; symlink `/usr/bin/lab`;
  placas de bonding sin conexión automática en NetworkManager.
- `scripts/lab` y `scripts/lab-vm`: comando `test`; el listado se movió a
  `list_scenarios` en `lib/lab.sh` (ya no está duplicado); `reset` y `up` incluyen `server`.
- `Makefile`: objetivo `test`; `lint` con fallback a Docker e incluye `tests/`.
- `.shellcheckrc` (`source-path=SCRIPTDIR`) y CI de lint.

**Bugs encontrados al probar**

- **`ec-05` no se podía aprobar.** `lsof +L1 /data` une las condiciones con O y listaba
  cualquier archivo abierto en `/data`, así que el check fallaba aun resuelto. Ahora usa
  `lsof -a +L1 /data`.
- **`sudo lab` no existía en Alma.** El `secure_path` de sudo en la familia Red Hat no
  incluye `/usr/local/bin`. Se agregó `/usr/bin/lab`.
- **NetworkManager configuraba las placas de bonding en Alma** con DHCP automático.

## Limitaciones conocidas

- **Disco del host**: quedaban ~22 GB libres antes de bajar las boxes. Los discos extra son
  *sparse*, pero conviene vigilar el espacio cuando haya escenarios de Storage.
- **VirtualBox sin probar.** La configuración está, pero solo se probó libvirt.
- **NBD en Alma**: el módulo `nbd` está, pero `nbd-client` no viene en los repos base (hace
  falta EPEL). Los escenarios de NBD tienen que instalarlo o correr solo en ubuntu.
- **Hostname**: Ubuntu muestra `ubuntu` y Alma `alma.lab.local` (cloud-init y la imagen de
  Alma tratan distinto el FQDN). No afecta a los escenarios.
- **`ec-00` se puede "arreglar solo"**: `man-db` trae un timer diario (en Ubuntu) que
  regenera el índice.
- **`ec-03` pone la CPU al 100 %** de un núcleo hasta frenar `cache-warmer` (con 2 CPU ya
  no traba la terminal).
- **`ec-05` no es persistente**: el montaje loop de `/data` no está en `/etc/fstab`.
- La CI solo corre el lint: las pruebas de escenarios necesitan VMs y se corren a mano con
  `make test`.

## Próximos pasos

- Teoría de los otros cuatro dominios, con la misma estructura (`teoria/README.md`).
- Fase 3, escenarios por dominio. Candidatos para empezar: `od-01-sysctl`,
  `od-02-cron-timers`, `net-01-ip-dns`, `st-01-lvm`.
- Quiz en terminal (`lab quiz`) a partir de las preguntas de autoevaluación.
