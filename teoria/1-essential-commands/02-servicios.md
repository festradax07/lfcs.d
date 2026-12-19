# 02 · Servicios con systemd

**Competencia:** Create, configure, and troubleshoot services · **Escenario:** `ec-02-servicio`
· **man:** `systemctl(1)`, `journalctl(1)`, `systemd.unit(5)`, `systemd.service(5)`, `systemd.exec(5)`, `systemd.directives(7)`

## Qué te pueden pedir

- Crear un servicio para un script o binario: que arranque en el boot, que se reinicie si
  falla, que corra como cierto usuario.
- Arreglar un servicio que no arranca.
- Cambiar la configuración de un servicio del sistema **sin editar su archivo original**.
- Habilitar, deshabilitar, enmascarar, cambiar el target por defecto.
- Leer logs de un servicio en un rango de tiempo o desde el último boot.

## Cómo funciona

### Unidades

systemd maneja **unidades**. Cada una es un archivo de texto con un tipo según su extensión:

| Tipo | Para qué |
|---|---|
| `.service` | Un proceso (demonio o tarea) |
| `.socket` | Un socket que activa un servicio cuando llega una conexión |
| `.timer` | Ejecución programada (el reemplazo de cron, ver Operations Deployment) |
| `.target` | Un grupo de unidades; un "punto de sincronización" (como los runlevels) |
| `.mount`, `.automount` | Montajes (Storage) |
| `.path` | Activa algo cuando cambia un archivo |

### Dónde viven y quién gana

| Directorio | Quién escribe ahí | Prioridad |
|---|---|---|
| `/etc/systemd/system/` | **El administrador (vos)** | Máxima |
| `/run/systemd/system/` | Generado en tiempo de ejecución, se borra al reiniciar | Media |
| `/usr/lib/systemd/system/` | Los paquetes (`apt`/`dnf`) | Mínima |

En Ubuntu `/lib` es un enlace a `/usr/lib`, así que `/lib/systemd/system` es lo mismo.

Si existe un archivo con el mismo nombre en `/etc`, **reemplaza entero** al de `/usr/lib`.
Para cambiar solo algunas líneas se usa un **drop-in**: un archivo `.conf` en
`/etc/systemd/system/<unidad>.d/`, que se **suma** a la unidad original.

**Nunca edites `/usr/lib/systemd/system/`**: la próxima actualización del paquete pisa tus
cambios.

### Anatomía de un servicio

```ini
[Unit]
Description=Latido del laboratorio
After=network-online.target        # orden: arrancar después de...
Wants=network-online.target        # dependencia blanda: pedir que también arranque

[Service]
Type=simple                        # por defecto; ver tabla abajo
User=heartbeat                     # usuario con el que corre el proceso
Group=heartbeat
WorkingDirectory=/opt/app
Environment=LOG_LEVEL=info
EnvironmentFile=-/etc/default/app  # el "-" significa: si no existe, no es error
ExecStartPre=/usr/bin/mkdir -p /run/app
ExecStart=/usr/local/bin/heartbeat.sh   # ruta ABSOLUTA, siempre
ExecReload=/bin/kill -HUP $MAINPID
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target         # qué hace "enable"
```

- **`[Unit]`**: descripción, dependencias (`Requires=`, `Wants=`) y orden (`After=`,
  `Before=`). Dependencia y orden son cosas distintas: `Wants=b` sin `After=b` arranca las
  dos **en paralelo**.
- **`[Service]`**: cómo se ejecuta. Las opciones de entorno (`User=`, `Nice=`, `Limit*=`)
  están en `systemd.exec(5)`.
- **`[Install]`**: solo la usa `systemctl enable`. **Sin `[Install]` no se puede
  habilitar**: `enable` responde que la unidad "has no installation config".

### Type=

| Type | El servicio está "arrancado" cuando… | Uso |
|---|---|---|
| `simple` (por defecto) | systemd lanzó el proceso | El programa queda en primer plano |
| `exec` | El binario se ejecutó con éxito | Como `simple`, pero detecta un binario inexistente al arrancar |
| `forking` | El proceso padre terminó (el demonio se fue a segundo plano) | Demonios clásicos; suele llevar `PIDFile=` |
| `oneshot` | El proceso **terminó** | Tareas que corren y salen; con `RemainAfterExit=yes` queda "active" |
| `notify` | El programa avisó con `sd_notify` | Programas que lo soportan |

Si un script queda en primer plano (un `while true`), es `simple`. Si un demonio "se va al
fondo" y la unidad es `simple`, systemd cree que murió.

### Restart=

| Valor | Reinicia si… |
|---|---|
| `no` (por defecto) | Nunca |
| `on-failure` | Sale con código ≠ 0, muere por una señal, o vence un timeout |
| `on-abnormal` | Muere por una señal o timeout (no por un código de salida ≠ 0) |
| `always` | Siempre, incluso si sale bien |

Límite de reinicios: si arranca y falla más de `StartLimitBurst=` veces (5 por defecto) en
`StartLimitIntervalSec=` (10 s), systemd deja de intentar y la unidad queda `failed`.
`systemctl reset-failed <unidad>` limpia el contador.

### enable, start, mask

Son operaciones **independientes**:

| | Ahora | En el próximo boot |
|---|---|---|
| `start` / `stop` | Arranca / detiene | Nada |
| `enable` / `disable` | Nada | Crea / borra el symlink en `<target>.wants/` |
| `enable --now` / `disable --now` | Las dos cosas | |
| `mask` | Impide arrancarla, ni a mano ni como dependencia | Symlink a `/dev/null` |

`enable` crea un symlink: `/etc/systemd/system/multi-user.target.wants/app.service →
/etc/systemd/system/app.service`. Por eso necesita `[Install]`.

`mask` crea `/etc/systemd/system/app.service → /dev/null`. **Si el archivo de la unidad
está en `/etc/systemd/system`, `mask` falla** ("File … already exists"): el symlink iría
en esa misma ruta. Para unidades propias, `disable --now` alcanza.

### Estados

`systemctl is-active` → `active`, `inactive`, `failed`, `activating`.
`systemctl is-enabled` → `enabled`, `disabled`, `static` (sin `[Install]`: no se puede
habilitar, la arranca otra unidad), `masked`, `indirect`.

## Comandos y archivos

### Ver

```bash
systemctl status app                  # estado, PID, últimas líneas del log
systemctl cat app                     # la unidad efectiva: original + drop-ins
systemctl show app -p Restart -p User # propiedades calculadas (ver todas: sin -p)
systemctl list-units --type=service --state=failed
systemctl list-unit-files --state=enabled
systemctl list-dependencies multi-user.target
systemctl get-default                 # target de arranque
```

`systemctl show` da el valor **efectivo** (después de aplicar drop-ins y defaults). Es lo
que usan los checks.

### Crear y modificar

```bash
vim /etc/systemd/system/app.service   # unidad propia
systemctl daemon-reload               # SIEMPRE después de tocar un archivo de unidad
systemctl enable --now app

systemctl edit app                    # crea un drop-in (override.conf) y hace daemon-reload
systemctl edit --full app             # copia la unidad entera a /etc para editarla
systemctl revert app                  # borra drop-ins y copias de /etc: vuelve al original
```

`systemctl edit` abre un editor con la unidad original comentada abajo. Lo que escribas
**entre los comentarios del principio** se guarda en
`/etc/systemd/system/app.service.d/override.conf`. Tiene que incluir el encabezado de la
sección:

```ini
[Service]
Restart=on-failure
```

Para **vaciar** una opción que se puede repetir (como `ExecStart=`) en un drop-in, primero
se asigna vacía:

```ini
[Service]
ExecStart=
ExecStart=/usr/local/bin/nuevo
```

Sin la línea vacía, systemd se queja de que un servicio `simple` tiene dos `ExecStart=`.

Para elegir el editor: `SYSTEMD_EDITOR=vim systemctl edit app` (o `EDITOR=vim`).

### Usuarios de sistema para servicios

```bash
useradd -r -s /usr/sbin/nologin -d /nonexistent heartbeat  # -r: UID de sistema (< 1000)
chown heartbeat: /var/log/heartbeat.log
```

Alternativa sin crear un usuario: `DynamicUser=yes` (systemd inventa uno efímero).

### Logs

```bash
journalctl -u app                     # todo el log de la unidad
journalctl -u app -b                  # desde el último boot
journalctl -u app -f                  # en vivo (como tail -f)
journalctl -u app --since "10 min ago"
journalctl -u app --since "2026-12-19 10:00" --until "2026-12-19 11:00"
journalctl -p err -b                  # solo errores (o peores) de este boot
journalctl -xeu app                   # el final, con explicaciones (-x)
journalctl -b -1                      # el boot anterior (si el journal es persistente)
journalctl --list-boots
```

### Diagnosticar

```bash
systemd-analyze verify /etc/systemd/system/app.service   # errores de sintaxis
systemd-analyze blame                 # qué tardó más en el boot
systemd-analyze critical-chain app.service
```

Códigos que aparecen en `systemctl status` (`status=203/EXEC`):

| Código | Causa |
|---|---|
| `200/CHDIR` | `WorkingDirectory=` no existe |
| `203/EXEC` | No se pudo ejecutar `ExecStart=`: ruta incorrecta, sin permiso de ejecución, sin shebang |
| `217/USER` | El `User=` no existe |
| `1`, `2`, … | El programa salió con ese código: mirá su propio log |

### Recorrido para un servicio que no arranca

1. `systemctl status app`: ¿qué código? ¿qué dicen las últimas líneas?
2. `journalctl -xeu app`: el log completo del intento.
3. `systemctl cat app`: ¿la unidad dice lo que creés? ¿hay drop-ins?
4. Probá el `ExecStart=` a mano, **como el mismo usuario**: `sudo -u app /ruta/binario`.
5. Corregí, `daemon-reload`, `restart`, y otra vez `status`.

### Targets

```bash
systemctl get-default                       # normalmente graphical o multi-user
systemctl set-default multi-user.target     # persistente
systemctl isolate rescue.target             # cambiar ahora (corta sesiones)
```

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| systemd | 255 | 252 |
| Unidades de paquetes | `/usr/lib/systemd/system` (`/lib` es un enlace) | `/usr/lib/systemd/system` |
| `nologin` | `/usr/sbin/nologin` | `/usr/sbin/nologin` (también `/sbin/nologin`) |
| Servicio SSH | `ssh.service` | `sshd.service` |
| Journal entre reinicios | **Sí** (`/var/log/journal` existe) | **No**: vive en `/run/log/journal` y se pierde |
| Config. de un servicio | `/etc/default/<servicio>` | `/etc/sysconfig/<servicio>` |

Para que Alma guarde el journal: `mkdir -p /var/log/journal` y
`systemctl restart systemd-journald` (o `Storage=persistent` en
`/etc/systemd/journald.conf`). Sin eso, `journalctl -b -1` no muestra nada.

Si al arrancar un servicio en Alma aparece `Permission denied` aunque los permisos de
archivo estén bien, puede ser SELinux: `ausearch -m avc -ts recent` o
`journalctl -t setroubleshoot`. El tema se ve en Operations Deployment.

## Encontrarlo sin internet

- `man systemd.directives` → buscá la directiva → te dice la página.
- `man systemd.service` → `/^ *Restart=` y `/^ *Type=`: las tablas de arriba salen de ahí.
- `man systemd.exec` → `User=`, `Nice=`, `Environment=`, `Limit*=`.
- `man systemd.unit` → `[Install]`, `WantedBy=`, rutas de búsqueda (`/UNIT FILE LOAD PATH`).
- `systemctl cat sshd` (o `ssh`): una unidad real de ejemplo para copiar la estructura.
- `man journalctl` → `/--since`: formatos de fecha aceptados.

## Persistencia

| Acción | ¿Sobrevive al reboot? |
|---|---|
| `systemctl start` | No: después del reboot, solo arranca si está habilitada |
| `systemctl enable` | Sí |
| Archivo en `/etc/systemd/system/` | Sí |
| Archivo en `/run/systemd/system/` | No |
| `systemctl set-property app CPUQuota=50%` | Sí (escribe un drop-in en `/etc/systemd/system.control/`) |
| `systemctl set-property --runtime …` | No |
| Logs en Alma sin `/var/log/journal` | No |

Para comprobar que un servicio arranca en el boot sin reiniciar:
`systemctl is-enabled app` y `systemctl list-dependencies multi-user.target | grep app`.

## Errores típicos

- **Olvidar `daemon-reload`.** systemd sigue usando la versión vieja de la unidad. `status`
  avisa: "unit file changed on disk".
- **Rutas relativas en `ExecStart=`.** Tiene que ser absoluta.
- **Script sin permiso de ejecución o sin shebang** (`#!/bin/bash`) → `203/EXEC`.
- **`enable` sin `[Install]`.** No falla del todo: avisa y no crea el symlink.
- **`start` cuando pedían "que arranque en el boot".** Falta `enable`.
- **Editar el archivo de `/usr/lib/`.** Funciona hasta la próxima actualización. Usá
  `systemctl edit`.
- **Un usuario sin permisos sobre los archivos que usa el servicio.** El proceso arranca y
  muere; el error está en `journalctl -u`.
- **`mask` sobre una unidad que vive en `/etc/systemd/system`.** Falla; usá `disable --now`.

## Autoevaluación

<details>
<summary>1. Creaste <code>/etc/systemd/system/app.service</code>, hiciste <code>systemctl enable app</code> y dice "has no installation config". ¿Qué falta?</summary>

La sección `[Install]` con `WantedBy=multi-user.target`. Después: `daemon-reload` y
`enable`.
</details>

<details>
<summary>2. <code>systemctl status</code> muestra <code>status=203/EXEC</code>. ¿Qué revisás?</summary>

Que la ruta de `ExecStart=` exista y sea absoluta, que tenga permiso de ejecución y, si es
un script, que empiece con un shebang.
</details>

<details>
<summary>3. Tenés que hacer que <code>nginx.service</code> se reinicie siempre que falle. ¿Dónde lo configurás?</summary>

En un drop-in: `systemctl edit nginx` con `[Service]` y `Restart=on-failure` (o `always`).
Después `systemctl restart nginx`. Comprobalo con `systemctl show -p Restart nginx`.
</details>

<details>
<summary>4. ¿Diferencia entre <code>disable</code> y <code>mask</code>?</summary>

`disable` saca el arranque automático, pero se puede arrancar a mano o como dependencia de
otra unidad. `mask` lo impide del todo (la unidad apunta a `/dev/null`).
</details>

<details>
<summary>5. El servicio falló ayer y hoy reiniciaste el servidor. ¿Cómo ves el log del boot anterior en Alma?</summary>

`journalctl -b -1 -u app`, pero solo si el journal es persistente. En Alma, por defecto, no
lo es: hay que crear `/var/log/journal` antes. Si no estaba, ese log se perdió.
</details>

<details>
<summary>6. Un servicio queda en <code>failed</code> y <code>start</code> responde "start request repeated too quickly". ¿Qué pasó y cómo seguís?</summary>

Superó `StartLimitBurst=` en `StartLimitIntervalSec=`. Corregí la causa, después
`systemctl reset-failed app` y `systemctl start app`.
</details>

## Práctica

`make start S=ec-02`
