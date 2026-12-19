# Escenarios

> ⚠️ **Spoilers.** La segunda parte de este archivo explica qué rompe cada `setup.sh` y qué
> verifica cada `check.sh`. Si todavía no resolviste un escenario, leé solo la tabla de
> abajo.

## Organización

```
scenarios/
├── 1-essential-commands/      ec-   (20 %)
│   ├── README.md              competencias del dominio; su título aparece en `lab list`
│   ├── ec-00-apropos/
│   ├── ec-01-git/
│   └── …
├── 2-operations-deployment/   od-   (25 %)
├── 3-networking/              net-  (25 %)
├── 4-storage/                 st-   (20 %)
└── 5-users-groups/            ug-   (10 %)
```

El número de la carpeta de dominio solo sirve para ordenar el listado. Los comandos usan el
id del escenario (`ec-02`), nunca la carpeta de dominio.

## Resumen

| Id | Competencia del LFCS | Practica | Respuestas en `/root/respuestas` |
|---|---|---|---|
| `ec-00-apropos` | (transversal) documentación del sistema | `mandb`, `apropos`, `man -k`, `whatis`, secciones del manual, `expand`, `tac`, `split` | `00-seccion`, `00-comando` |
| `ec-01-git` | Basic Git Operations | `git log`, `revert`, tags anotados, ramas, `clone` | `01-autor` |
| `ec-02-servicio` | Create, configure, and troubleshoot services | unidades systemd, `[Install]`, `Restart=`, `User=`, usuarios de sistema | — |
| `ec-03-rendimiento` | Monitor and troubleshoot system performance and services | `top`, `ps`, `pidstat`, `iotop`, de PID a unidad, `mask`, `Nice=` | `03-cpu`, `03-io` |
| `ec-04-restricciones` | Determine application and service specific constraints | `ss`/`lsof` para puertos, `LimitNOFILE=`, `/proc/<pid>/limits`, drop-ins | `04-limite` |
| `ec-05-disco` | Troubleshoot diskspace issues | `df`, `du`, archivos ocultos, archivos borrados pero abiertos (`lsof +L1`) | `05-oculto` |
| `ec-06-ssl` | Work with SSL certificates | `openssl x509`, `pkey`, `genpkey`, `req -x509`, SAN | `06-expira`, `06-clave` |

Todos se pueden resolver en cualquiera de los dos nodos.

---

## Detalle (spoilers)

### ec-00-apropos

- **Setup**: borra `/var/cache/man/*` (el índice de `apropos`) y genera en `/opt/lab/00`
  `datos.tsv` (con tabulaciones), `numeros.txt` (1–20) y `grande.txt` (450 líneas).
- **Qué se espera**: regenerar el índice con `mandb`; usar `expand`, `tac` y `split -l 100`;
  saber que el formato de un archivo de configuración está en la sección 5 (`man 5 fstab`);
  encontrar `prlimit`.
- **Check**: `apropos partition` devuelve algo; `datos.txt` es igual a `expand datos.tsv`;
  `invertido.txt` es igual a `tac numeros.txt`; hay 5 `parte_*` de ≤100 líneas que juntos
  reconstruyen el original; respuestas `5` y `prlimit`.

### ec-01-git

- **Setup**: repo en `/opt/lab/01/app` con 4 commits de autores distintos. El tercero
  (`chore: ajustar workers`, de Leo) cambia `workers=4` por `workers=0`. Guarda el HEAD
  original en `/var/lib/lab/01-head-original`.
- **Qué se espera**: `git revert` del commit roto (no `reset` ni `rebase`), `git tag -a
  v1.0.1`, `git switch -c hotfix/logging v1.0.1` con un commit propio, `git clone` a
  `/srv/app`, y `git log` para encontrar el autor.
- **Check**: el HEAD original sigue siendo ancestro de `main`; hay un commit
  `Revert "chore: ajustar workers"` y `workers=4`; `v1.0.1` es un objeto tag (anotado) sobre
  un commit de `main`; la rama hotfix sale del tag y tiene `log_level=debug` mientras `main`
  sigue con `info`; el clon tiene `origin` apuntando al repo original; autor
  `ana.logs@lab.local`.

### ec-02-servicio

- **Setup**: `/usr/local/bin/heartbeat.sh` sin permiso de ejecución; la unidad apunta a
  `/usr/local/bin/heartbeat` (sin `.sh`) y no tiene `[Install]`. Intenta arrancarla para que
  quede en estado fallido.
- **Qué se espera**: `journalctl -u` / `systemctl status` para ver los errores; `chmod +x`;
  corregir `ExecStart`; agregar `WantedBy=multi-user.target`, `Restart=on-failure`,
  `User=heartbeat`; crear el usuario con `useradd -r -s /usr/sbin/nologin`; darle permiso
  sobre el log; `daemon-reload` y `enable --now`.
- **Check**: activa y habilitada; `Restart` en `on-failure|on-abnormal|always`; usuario con
  UID < 1000 y shell `nologin`/`false`; el `MainPID` corre como `heartbeat`; el log crece en
  6 segundos.

### ec-03-rendimiento

- **Setup**: dos unidades con `Restart=always`: `cache-warmer.service` (bucle infinito de
  CPU) y `metrics-flush.service` (un hijo `dd` escribe 20 MB con `fsync` cada segundo).
- **Qué se espera**: encontrar los PIDs con `top`/`pidstat -d`, pasar a la unidad con
  `systemctl status <pid>` o `ps -o unit=`; `systemctl disable --now` la primera (`mask` no
  funciona mientras el archivo de la unidad esté en `/etc/systemd/system`, porque el
  symlink a `/dev/null` iría justo ahí);
  `Nice=15` en la segunda con `systemctl edit` y reiniciarla.
- **Check**: respuestas correctas; `cache-warmer` inactiva y `disabled`/`masked`, y sigue
  muerta a los 4 s; `metrics-flush` activa, habilitada, con `Nice>=15` en la unidad y en el
  proceso.
- **Nota**: con 1 CPU por nodo, el nodo va lento hasta que se resuelve la primera parte.

### ec-04-restricciones

- **Setup**: `legacy-proxy.service` (habilitado, `Restart=always`) ocupa el puerto 8080 y
  responde 503. `lab-api.service` necesita ~3000 descriptores pero tiene
  `LimitNOFILE=1024`, así que falla dos veces: por el límite y por el puerto.
- **Qué se espera**: `ss -tlnp` para ver quién usa el 8080; `disable --now` o `mask` del
  proxy; `systemctl edit lab-api` con `LimitNOFILE=4096` (o más); reiniciar; leer
  `/proc/<pid>/limits`.
- **Check**: `lab-api` activa; `curl localhost:8080` devuelve `ok`; `LimitNOFILESoft>=4096`
  en la unidad y en el proceso; proxy detenido y deshabilitado; la respuesta coincide con
  el límite soft del proceso.

### ec-05-disco

- **Setup**: crea una imagen ext4 de 200 MB en `/var/lib/lab/05-data.img` y la monta por
  loop en `/data` (no toca el disco real). Llena con logs archivados (60 MB), un blob en
  `/data/cache/.tmp` (50 MB) y logs vigentes. `log-shipper.service` escribe 60 MB y borra su
  archivo mientras lo mantiene abierto.
- **Qué se espera**: ver que `df` y `du` no cuadran; `du -sh /data/.[!.]* /data/*/.[!.]*`
  o `du -a` para el oculto; `lsof +L1` para el archivo borrado; reiniciar el servicio (o
  truncar vía `/proc/<pid>/fd/N`) para liberar; borrar archivados u oculto.
- **Check**: uso de `/data` < 50 %; hash de los logs vigentes intacto; `log-shipper`
  activo; `lsof -a +L1 /data` no muestra nada (con `-a`: sin él, lsof une las condiciones
  con O y lista todo lo abierto en `/data`); respuesta `/data/cache/.tmp`.
- **Nota**: el montaje no está en `/etc/fstab`, así que no sobrevive un reboot. Es a
  propósito: el escenario no evalúa persistencia de montajes.

### ec-06-ssl

- **Setup**: en `/opt/lab/06`, un `server.crt` autofirmado con validez aleatoria (30–329
  días) y dos claves RSA; cuál de `key-a.pem`/`key-b.pem` es la correcta cambia en cada
  setup.
- **Qué se espera**: `openssl x509 -noout -enddate`; comparar la clave pública del
  certificado con la de cada clave (`-pubkey` vs `pkey -pubout`, o los módulos);
  `openssl genpkey` + `chmod 600`; `openssl req -x509 -days 365 -subj "/CN=lab.internal"
  -addext "subjectAltName=DNS:lab.internal,DNS:www.lab.internal"`.
- **Check**: fecha exacta; clave correcta; `lab.key` RSA 2048, de root, modo 600; `lab.crt`
  corresponde a la clave, es autofirmado, tiene el CN y los dos SAN, y vence entre 364 y 366
  días.

---

## Escribir un escenario nuevo

1. Elegir el dominio y crear `scenarios/<dominio>/<prefijo>-NN-<tema>/`. El id tiene que ser
   único en todo el repo (por ejemplo `od-01-sysctl`).
2. **`README.md`**: la primera línea es `# <título>` (la usa `lab list`). Después el
   dominio y la competencia oficial, el contexto, las tareas como estado final esperado, y
   `Verificá con sudo lab check <id>.`
3. **`setup.sh`**:
   - Empieza con `source /vagrant/lib/lab.sh` y `prepare`.
   - Es **idempotente**: primero limpia lo que pudo haber dejado una corrida anterior
     (`purge_unit`, `rm -rf` de sus directorios, `rm -f "$ANS"/NN-*`), después arma el estado.
   - Si necesita datos para el check (hashes, HEAD original), los guarda en `$LAB_STATE`.
   - Usa `is_debian` cuando el comando cambia entre familias.
   - Termina con `echo "Escenario <id> listo."`.
4. **`check.sh`**: `require_root`, una función por verificación, una línea `check` por
   tarea, `summary` al final. Verifica el estado, no el método. Si algo tiene que ser
   persistente, lo verifica en la configuración y en el proceso que está corriendo.
5. **`tests/solutions/<id>.sh`**: una solución automática (ver
   [componentes.md](componentes.md#testssolutions)).
6. `make test S=<id>` y `make test S=<id> NODE=alma`. Comprueba la idempotencia del setup,
   que el check falle sin resolver y que pase con la solución.
7. Correr `make lint`.
8. Si la competencia todavía no tiene guía teórica, escribirla en `teoria/<dominio>/`
   siguiendo la estructura de `teoria/README.md`, y enlazarla desde el `README.md` del
   escenario (línea `**Teoría:**`).
9. Actualizar la tabla de cobertura del README raíz, el README del dominio y este archivo.
