# 05 · Problemas de espacio en disco

**Competencia:** Troubleshoot diskspace issues · **Escenario:** `ec-05-disco`
· **man:** `df(1)`, `du(1)`, `find(1)`, `lsof(8)`, `journalctl(1)`, `journald.conf(5)`, `logrotate(8)`, `tune2fs(8)`

## Qué te pueden pedir

- Liberar espacio en un filesystem lleno sin borrar lo que no se debe.
- Encontrar qué directorio o archivo ocupa más.
- Explicar (y resolver) por qué `df` dice que el disco está lleno y `du` no lo encuentra.
- Resolver "No space left on device" cuando `df -h` muestra espacio libre.
- Reducir el espacio del journal o de los logs, de forma persistente.

## Cómo funciona

### df y du miden cosas distintas

- **`df`** le pregunta al **filesystem** cuántos bloques tiene ocupados. Es la verdad sobre
  el espacio.
- **`du`** recorre **los nombres de archivo** que puede ver y suma sus tamaños.

Cuando no coinciden, hay espacio ocupado por algo que `du` no ve:

| Causa | Cómo se detecta | Cómo se resuelve |
|---|---|---|
| **Archivo borrado pero abierto** por un proceso | `lsof +L1` | Reiniciar el proceso, o truncar el archivo por `/proc/<PID>/fd/<N>` |
| **Archivos tapados por un montaje** (se escribieron en `/data` antes de montar algo ahí) | `du` de un bind mount de `/` | Desmontar o usar un bind mount y borrar |
| **Bloques reservados para root** (ext4: 5 % por defecto) | `tune2fs -l` → `Reserved block count` | No es un error; `tune2fs -m` lo cambia |
| Sin permisos para leer algunos directorios | `du` muestra "Permission denied" | Correr `du` como root |

### Un archivo borrado no libera espacio mientras esté abierto

Un archivo se borra de verdad cuando se cumplen las dos cosas: **no quedan nombres**
(*links*) que apunten a él y **ningún proceso lo tiene abierto**. `rm` solo quita el nombre.
Si un proceso todavía tiene el archivo abierto, sus bloques siguen ocupados: `du` ya no lo
ve (no tiene nombre) y `df` sí lo cuenta.

Es el caso típico de un log enorme que alguien borró con `rm` mientras el servicio seguía
escribiendo. `lsof +L1` lista los archivos abiertos con menos de 1 link (borrados).

Para liberarlo:

- **Reiniciar el proceso** (`systemctl restart app`): cierra el archivo y el kernel libera
  los bloques.
- **Truncarlo sin reiniciar**: `: > /proc/<PID>/fd/<N>`, donde `<N>` es el descriptor que
  muestra `lsof` en la columna `FD` (por ejemplo, `3w` → 3).

La forma correcta de vaciar un log abierto, sin borrarlo, es `truncate -s 0 archivo` o
`: > archivo`.

### Espacio libre y aun así "No space left on device": inodos

Cada archivo ocupa un **inodo** además de sus bloques. En ext4 la cantidad de inodos se fija
al crear el filesystem. Millones de archivos chicos (sesiones, colas de correo, caché)
pueden agotar los inodos con el disco casi vacío. `df -i` lo muestra.

En XFS los inodos se asignan de forma dinámica y es mucho más raro quedarse sin ellos.

### Bloques reservados (ext4)

ext4 reserva un 5 % del filesystem para root, para que el sistema siga funcionando cuando un
usuario llena el disco. Por eso `df` puede mostrar `Size` mayor que `Used + Avail`, y un
usuario común ve "disco lleno" al 95 %.

`tune2fs -m 1 /dev/vdb1` baja la reserva al 1 %. En discos de datos grandes es habitual. XFS
no tiene esta reserva.

## Comandos y archivos

### Diagnóstico

```bash
df -h                              # espacio por filesystem
df -hT                             # con el tipo (ext4, xfs, tmpfs)
df -i                              # inodos
df -h /var                         # en qué filesystem está una ruta

du -sh /var                        # total de un directorio
du -h --max-depth=1 /var | sort -h # tamaño de cada subdirectorio, ordenado
du -xh --max-depth=1 / | sort -h   # -x: sin cruzar a otros filesystems
du -sh /data/* /data/.[!.]*        # incluye los ocultos (el * solo no los ve)
du -ah /data | sort -h | tail -20  # los 20 archivos y directorios más grandes

find / -xdev -type f -size +100M -exec ls -lh {} +   # archivos de más de 100 MB
find /var/log -type f -mtime +30                     # modificados hace más de 30 días
find /tmp -xdev -type f | wc -l                      # cuántos archivos (para inodos)

lsof -nP +L1                       # archivos borrados que siguen abiertos
lsof -nP -a +L1 /data              # solo los de /data (-a: deben cumplirse las dos)
```

**`du -sh *` no incluye archivos ni directorios ocultos.** Si el número no cierra, buscá
nombres que empiecen con punto: `du -sh .[!.]*` o `du -ah | sort -h`.

**`-a` en `lsof`**: sin él, las condiciones se suman con O. `lsof +L1 /data` lista los
borrados de **todo** el sistema **y** todo lo abierto en `/data`.

### Archivos tapados por un montaje

```bash
mkdir /mnt/raiz
mount --bind / /mnt/raiz           # ve / sin los montajes de encima
du -sh /mnt/raiz/data              # lo que quedó escondido debajo de /data
umount /mnt/raiz
```

### Lugares que suelen crecer

| Qué | Dónde | Cómo se limpia |
|---|---|---|
| Journal de systemd | `/var/log/journal` | `journalctl --vacuum-size=200M` o `--vacuum-time=7d` |
| Logs de texto | `/var/log` | `logrotate`, borrar los `.gz`/`.1` viejos |
| Caché de paquetes (Ubuntu) | `/var/cache/apt/archives` | `apt clean` |
| Caché de paquetes (Alma) | `/var/cache/dnf` | `dnf clean all` |
| Kernels viejos (Ubuntu) | `/boot`, `/usr/lib/modules` | `apt autoremove --purge` |
| Kernels viejos (Alma) | `/boot`, `/usr/lib/modules` | `dnf remove --oldinstallonly` (se conservan `installonly_limit=3`) |
| Contenedores e imágenes | `/var/lib/containers`, `~/.local/share/containers` | `podman system prune -a` |
| Core dumps | `/var/lib/systemd/coredump` | `coredumpctl list`, borrar |
| Temporales | `/tmp`, `/var/tmp` | Con cuidado: algunos son de procesos vivos |

### Journal: limitar de forma persistente

`journalctl --vacuum-*` libera espacio **ahora**, pero el journal vuelve a crecer. Para
limitarlo:

```ini
# /etc/systemd/journald.conf.d/tamaño.conf
[Journal]
SystemMaxUse=200M
```

```bash
systemctl restart systemd-journald
journalctl --disk-usage
```

### logrotate

Rota, comprime y borra logs viejos. Corre una vez por día (`logrotate.timer`).
Configuración general en `/etc/logrotate.conf` y una por programa en `/etc/logrotate.d/`:

```
/var/log/app/*.log {
    daily
    rotate 7            # conservar 7 rotaciones
    compress
    delaycompress
    missingok
    notifempty
    copytruncate        # copia y trunca: para programas que no reabren el log
}
```

Sin `copytruncate`, logrotate renombra el archivo y el programa sigue escribiendo en el
viejo (abierto) hasta que se le avisa (`postrotate` con `systemctl reload` o `kill -HUP`).

Probar sin ejecutar: `logrotate -d /etc/logrotate.d/app`. Forzar una rotación:
`logrotate -f /etc/logrotate.d/app`.

### Agrandar en vez de borrar

Si el espacio es legítimo, la solución es más disco: `lvextend -r -L +5G /dev/vg/lv` agranda
el volumen lógico y el filesystem juntos. Se ve en Storage.

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| Filesystem raíz (en el lab) | ext4 | xfs |
| Bloques reservados para root | Sí, 5 % (`tune2fs`) | No (XFS no reserva) |
| Inodos | Fijos al crear (`mkfs.ext4 -N`/`-i`) | Dinámicos |
| Info del filesystem | `tune2fs -l /dev/vda1` | `xfs_info /` |
| Journal persistente | Sí, en `/var/log/journal` | No: en `/run/log/journal` (RAM), hasta crear `/var/log/journal` |
| Caché de paquetes | `/var/cache/apt` | `/var/cache/dnf` |

Ojo en Alma: como el journal vive en `/run` (un `tmpfs` en RAM), el que se llena es `/run`, no
`/var`. `df -h /run` lo muestra.

## Encontrarlo sin internet

- `man du` → `/max-depth`, `/-x`.
- `man find` → `/-size` (las unidades: `k`, `M`, `G`) y `/-mtime`.
- `man lsof` → `/+L` (archivos por cantidad de links) y `/^ *-a ` (combinar con Y).
- `man journalctl` → `/vacuum`; `man journald.conf` → `/SystemMaxUse`.
- `man logrotate` → `/copytruncate`, `/rotate count`.
- `man tune2fs` → `/-m reserved`.
- `apropos -s 8 ext4`: herramientas de ext4.

## Persistencia

| Acción | ¿Persistente? |
|---|---|
| `rm`, `truncate`, `--vacuum-*` | El espacio liberado, sí; pero si la causa sigue, se vuelve a llenar |
| `SystemMaxUse=` en `journald.conf` | Sí |
| Regla en `/etc/logrotate.d/` | Sí |
| `mount` de una imagen o disco | No, salvo que esté en `/etc/fstab` |
| `tune2fs -m` | Sí (queda en el superbloque) |

## Errores típicos

- **Borrar un log abierto con `rm`.** No libera nada hasta reiniciar el proceso. Truncalo.
- **Borrar lo que no se debe.** Si la tarea dice que algo se conserva, no lo toques aunque
  sea lo más grande. Leé el enunciado antes de borrar.
- **`du -sh *` sin los ocultos.** Se pierde `.cache`, `.tmp` y similares.
- **`du` cruzando filesystems.** Sin `-x`, `du /` suma `/proc`, `/run` y otros montajes.
- **Mirar solo `df -h`.** Si hay espacio y aun así falla, es `df -i`.
- **Vaciar el journal sin limitarlo.** Vuelve a crecer. Configurá `SystemMaxUse=`.

## Autoevaluación

<details>
<summary>1. <code>df -h /var</code> dice 95 %, pero <code>du -sh /var</code> suma la mitad. ¿Qué buscás?</summary>

Archivos borrados que siguen abiertos: `lsof -nP +L1` (o `lsof -nP -a +L1 /var`). Si no hay,
archivos tapados por un montaje (bind mount de `/` y `du`).
</details>

<details>
<summary>2. <code>lsof</code> muestra <code>/var/log/app.log (deleted)</code> abierto por PID 812, fd <code>4w</code>. ¿Cómo liberás el espacio sin reiniciar?</summary>

`: > /proc/812/fd/4` (lo trunca a 0). Si se puede reiniciar: `systemctl restart` de la
unidad del PID 812.
</details>

<details>
<summary>3. "No space left on device" al crear un archivo, pero <code>df -h</code> muestra 40 % libre. ¿Qué pasa?</summary>

Se agotaron los inodos: `df -i`. Hay que encontrar el directorio con millones de archivos
(`find <fs> -xdev -type f | cut -d/ -f2-3 | sort | uniq -c | sort -n`) y limpiarlo.
</details>

<details>
<summary>4. ¿Cómo hacés que el journal no ocupe más de 300 MB, también después de reiniciar?</summary>

`/etc/systemd/journald.conf.d/<algo>.conf` con `[Journal]` y `SystemMaxUse=300M`, después
`systemctl restart systemd-journald`. `journalctl --vacuum-size=300M` libera lo que sobra
ya.
</details>

<details>
<summary>5. ¿Por qué un usuario común ve "disco lleno" en ext4 cuando <code>df</code> marca 95 %?</summary>

ext4 reserva por defecto un 5 % de los bloques para root.
</details>

## Práctica

`make start S=ec-05`
