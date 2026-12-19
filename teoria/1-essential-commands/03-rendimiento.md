# 03 · Rendimiento del sistema y de los servicios

**Competencia:** Monitor and troubleshoot system performance and services · **Escenario:** `ec-03-rendimiento`
· **man:** `top(1)`, `ps(1)`, `pidstat(1)`, `vmstat(8)`, `iostat(1)`, `sar(1)`, `free(1)`, `nice(1)`, `renice(1)`, `kill(1)`, `signal(7)`, `proc(5)`

## Qué te pueden pedir

- Encontrar el proceso (y el servicio) que consume CPU, memoria o disco.
- Detenerlo, limitarlo o bajarle la prioridad, de forma persistente.
- Decir cuál es la carga, cuánta memoria libre hay, si hubo un OOM.
- Activar la recolección de estadísticas y leer el historial con `sar`.

## Cómo funciona

### Load average

`uptime` y `top` muestran tres números: el promedio de procesos **ejecutándose o esperando
CPU o disco** en el último minuto, 5 y 15 minutos.

- Se interpreta contra la cantidad de CPU (`nproc`): load 2 con 2 CPU es "lleno"; con 8,
  tranquilo.
- En Linux incluye los procesos en estado `D` (esperando E/S). Un load alto con la CPU
  ociosa suele ser **disco**, no CPU.
- Que el de 1 minuto sea mayor que el de 15 indica que el problema empeora.

### Dónde se va la CPU

La línea `%Cpu(s)` de `top`:

| Campo | Significa | Si es alto… |
|---|---|---|
| `us` | Código de usuario | Un programa calcula mucho |
| `sy` | Kernel (llamadas al sistema) | Mucha E/S, muchos procesos creándose |
| `ni` | Usuario con *nice* > 0 | Procesos ya de baja prioridad |
| `id` | Ocioso | — |
| `wa` | Esperando E/S | **Cuello de botella en disco** |
| `st` | Robado por el hipervisor | La VM no recibe la CPU que pide |

### Memoria

`free -h`: la columna que importa es **`available`**, no `free`. Linux usa la memoria libre
como caché de disco (`buff/cache`) y la devuelve cuando hace falta; poca memoria "free" es
normal.

Cuando la memoria y la swap se acaban, el **OOM killer** del kernel mata un proceso. Queda
registrado en el log del kernel:

```bash
journalctl -k | grep -i 'out of memory'
dmesg -T | grep -i oom
```

### Estados de un proceso

En la columna `S`/`STAT` de `ps` y `top`:

| Estado | Significa |
|---|---|
| `R` | Corriendo o listo para correr |
| `S` | Durmiendo (esperando algo; interrumpible). La mayoría de los procesos |
| `D` | Esperando E/S, **no interrumpible**: ni `kill -9` lo saca hasta que vuelva la E/S |
| `Z` | Zombi: terminó y el padre no recogió su estado. No consume recursos; se arregla en el padre |
| `T` | Detenido (`Ctrl+Z`, `SIGSTOP`) |

### Prioridad: nice

El valor *nice* va de **-20** (máxima prioridad) a **19** (mínima); por defecto, 0. Más
"amable" = menos CPU cuando hay competencia. Solo root puede **bajar** el nice (dar más
prioridad).

Para un servicio, la forma persistente es `Nice=` en la unidad. `renice` sobre el PID se
pierde cuando el proceso se reinicia.

Equivalente para disco: `ionice` (clases idle, best-effort, realtime) o `IOSchedulingClass=`
y `IOSchedulingPriority=` en la unidad.

### De un PID a su servicio

Cada servicio vive en su propio **cgroup**, así que cualquier proceso que lance (hijos,
nietos) queda asociado a la unidad. Por eso un proceso con un nombre engañoso se puede
rastrear:

```bash
systemctl status <PID>          # muestra la unidad a la que pertenece el PID
ps -o pid,unit,cmd -p <PID>     # columna "unit"
cat /proc/<PID>/cgroup          # 0::/system.slice/app.service
```

Si matás el proceso de un servicio con `Restart=always`, systemd lo vuelve a lanzar. Hay
que actuar sobre la **unidad**, no sobre el PID.

## Comandos y archivos

### Vista general

```bash
uptime                       # carga
nproc                        # cantidad de CPU
free -h                      # memoria
vmstat 1 5                   # 5 muestras de 1 s: r (cola de CPU), b (en D), si/so (swap), wa
top                          # interactivo
systemd-cgtop                # top por unidad/cgroup: qué SERVICIO consume
```

Teclas de `top`: `P` ordena por CPU, `M` por memoria, `1` muestra cada CPU, `k` mata un
PID, `r` hace renice, `c` muestra el comando completo, `q` sale. `top -b -n 1` imprime una
vez (sirve para `grep` o para guardar la salida).

### Procesos

```bash
ps aux --sort=-%cpu | head                  # los que más CPU usan
ps aux --sort=-%mem | head                  # los que más memoria usan
ps -eo pid,ppid,user,ni,stat,%cpu,%mem,unit,cmd --sort=-%cpu | head
ps -ef --forest                             # árbol padre/hijo
pgrep -a nombre                             # PID y comando de los que coinciden
pstree -p                                   # árbol con PIDs (paquete psmisc)
```

`%CPU` en `ps` es el promedio **desde que arrancó el proceso**; en `top` es el del último
intervalo. Para ver lo que pasa ahora, usá `top` o `pidstat`.

### sysstat: pidstat, iostat, sar

```bash
pidstat 1 5                  # CPU por proceso, 5 muestras de 1 s
pidstat -d 1 5               # E/S de disco por proceso (kB_rd/s, kB_wr/s)
pidstat -r 1 5               # memoria por proceso
pidstat -t -p <PID> 1        # por hilo
iostat -xz 1 3               # por disco: %util, await (latencia), r/s, w/s
sar -u                       # CPU de hoy (historial)
sar -r                       # memoria
sar -d                       # discos
sar -q                       # cola y load average
sar -u -s 10:00:00 -e 11:00:00          # un rango de hoy
sar -u -f /var/log/sa/sa18              # Alma: otro día (Ubuntu: /var/log/sysstat/sa18)
```

**`sar` solo tiene historial si sysstat recolecta datos** (ver Ubuntu vs Alma).

Para disco también existe `iotop -o` (solo los procesos que están haciendo E/S), pero no
viene instalado en ninguna de las dos distribuciones: el paquete es `iotop` en las dos.
`pidstat -d` sí viene, con sysstat.

### Actuar

```bash
renice -n 15 -p <PID>                # baja la prioridad (temporal)
nice -n 10 comando                   # lanzar con nice 10
kill <PID>                           # SIGTERM (15): pide terminar
kill -9 <PID>                        # SIGKILL: mata sin dejar limpiar (último recurso)
kill -HUP <PID>                      # SIGHUP: muchos demonios recargan la configuración
pkill -f patrón                      # por línea de comandos
systemctl kill app                   # señal a TODOS los procesos de la unidad

systemctl disable --now app          # parar y que no vuelva
systemctl edit app                   # [Service] Nice=15 → restart
systemctl set-property app CPUQuota=20%   # límite duro de CPU (persistente)
systemctl set-property app MemoryMax=200M
```

`set-property` aplica **en caliente** y escribe un drop-in en
`/etc/systemd/system.control/`. `Nice=` no se puede cambiar así: va con `systemctl edit` y
un `restart`.

### Señales

`man 7 signal` tiene la tabla completa. Las del examen:

| Señal | Número | Uso |
|---|---|---|
| `SIGHUP` | 1 | Recargar configuración |
| `SIGINT` | 2 | `Ctrl+C` |
| `SIGKILL` | 9 | Matar sin posibilidad de evitarlo |
| `SIGTERM` | 15 | Terminar de forma ordenada (por defecto en `kill`) |
| `SIGSTOP` / `SIGCONT` | 19 / 18 | Pausar / continuar |

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| sysstat recolecta | **No**: `/etc/default/sysstat` trae `ENABLED="false"` | **Sí**, por defecto |
| Activar la recolección | `ENABLED="true"` en `/etc/default/sysstat` + `systemctl enable --now sysstat` | `systemctl enable --now sysstat` |
| Archivos de `sar` | `/var/log/sysstat/saDD` | `/var/log/sa/saDD` |
| Timers de sysstat | `sysstat-collect.timer` (cada 10 min), `sysstat-summary.timer` | Los mismos |
| `iotop` | No instalado (`iotop` o `iotop-c`) | No instalado (`iotop`) |
| PSI (`/proc/pressure/`) | Disponible | **Desactivado** (hace falta `psi=1` en el kernel) |

PSI (*pressure stall information*) dice qué porcentaje del tiempo hubo tareas esperando
CPU, memoria o E/S: `cat /proc/pressure/io`. Útil en Ubuntu; en Alma no está.

## Encontrarlo sin internet

- `man top` → `/TASK and CPU States` (sección 2b): explica `us`, `sy`, `wa`, `st`.
- `man ps` → `/STANDARD FORMAT SPECIFIERS`: todas las columnas que acepta `-o` (`unit`, `ni`, `stat`).
- `man ps` → `/PROCESS STATE CODES`: los estados `R`, `S`, `D`, `Z`.
- `man vmstat` → `/FIELD DESCRIPTION FOR VM MODE`: qué es `r`, `b`, `si`, `so`, `wa`.
- `man sar` → `/^ *-u`, `-r`, `-d`; y `/FILES` para la ruta de los datos.
- `man 7 signal`: números y comportamiento de las señales.
- `man systemd.exec` → `/^ *Nice=`; `man systemd.resource-control` → `/CPUQuota`.

## Persistencia

| Acción | ¿Persistente? |
|---|---|
| `renice`, `kill`, `systemctl stop` | No |
| `Nice=` en un drop-in (`systemctl edit`) | Sí |
| `systemctl set-property` | Sí (`--runtime` para que no lo sea) |
| `systemctl disable` / `mask` | Sí |
| Activar sysstat | Sí, si además se habilita (`enable`) |

## Errores típicos

- **Matar el PID de un servicio con `Restart=always`.** Vuelve a los 2 segundos con otro
  PID. Hay que detener o deshabilitar la unidad.
- **`renice` cuando pedían algo persistente.** Se pierde al reiniciar el servicio. Va
  `Nice=` en la unidad.
- **Confiar en `%CPU` de `ps`.** Es el promedio de toda la vida del proceso. Usá `top` o
  `pidstat 1`.
- **Buscar al que escribe en disco por nombre.** El que escribe puede ser un hijo efímero
  (`dd`, `tar`, `rsync`). `pidstat -d 1` lo muestra y `ps -o unit=` lo lleva a su unidad.
- **Leer `free` como memoria disponible.** Es `available`.
- **`sar` sin datos en Ubuntu.** La recolección viene apagada.

## Autoevaluación

<details>
<summary>1. Load average 6 en una máquina con 2 CPU, pero <code>top</code> muestra 90 % <code>id</code>. ¿Dónde buscás?</summary>

En el disco: hay procesos en estado `D` esperando E/S. Mirá `wa` en `top`, `iostat -xz 1`
(`%util`, `await`) y `pidstat -d 1` para ver quién.
</details>

<details>
<summary>2. Un proceso llamado <code>worker</code> come CPU. ¿Cómo sabés qué servicio lo lanzó?</summary>

`systemctl status <PID>` o `ps -o unit= -p <PID>`. También `cat /proc/<PID>/cgroup`.
</details>

<details>
<summary>3. Lo matás con <code>kill -9</code> y a los segundos vuelve con otro PID. ¿Por qué y qué hacés?</summary>

La unidad tiene `Restart=always` (u `on-failure`). Hay que actuar sobre la unidad:
`systemctl disable --now <unidad>` (o `mask` si el archivo está en `/usr/lib`).
</details>

<details>
<summary>4. Pedido: el servicio <code>backup</code> tiene que correr con nice 15, también después de reiniciar. ¿Cómo?</summary>

`systemctl edit backup` → `[Service]` / `Nice=15` → `systemctl restart backup`. Comprobá
con `systemctl show -p Nice backup` y `ps -o ni= -p $(systemctl show -p MainPID --value backup)`.
</details>

<details>
<summary>5. En Ubuntu, <code>sar -u</code> dice que no encuentra el archivo de datos. ¿Qué falta?</summary>

Activar la recolección: `ENABLED="true"` en `/etc/default/sysstat` y
`systemctl enable --now sysstat`. El historial empieza a juntarse desde ese momento.
</details>

<details>
<summary>6. ¿Cómo sabés si el kernel mató un proceso por falta de memoria?</summary>

`journalctl -k | grep -i 'out of memory'` o `dmesg -T | grep -i oom`: aparece "Out of
memory: Killed process <PID> (<nombre>)".
</details>

## Práctica

`make start S=ec-03`
