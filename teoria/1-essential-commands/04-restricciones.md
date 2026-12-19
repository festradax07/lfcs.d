# 04 · Restricciones de aplicaciones y servicios

**Competencia:** Determine application and service specific constraints · **Escenario:** `ec-04-restricciones`
· **man:** `ss(8)`, `lsof(8)`, `fuser(1)`, `prlimit(1)`, `systemd.exec(5)`, `systemd.resource-control(5)`, `proc(5)`, `capabilities(7)`

"Restricciones" son todas las razones por las que un programa correcto no funciona en *este*
sistema: el puerto está ocupado, no puede abrir más archivos, no tiene permiso, systemd lo
encierra, SELinux lo bloquea. La competencia es **encontrar cuál** y ajustarla para ese
servicio, sin abrir todo el sistema.

## Qué te pueden pedir

- Averiguar qué proceso o servicio usa un puerto, y liberarlo o mover uno de los dos.
- Leer los límites de un proceso en ejecución (archivos abiertos, procesos, memoria).
- Subir un límite **solo para un servicio**, de forma persistente.
- Limitar cuánta CPU o memoria puede usar un servicio.
- Diagnosticar un "Permission denied" que no es de permisos de archivo.
- Ver de qué depende un servicio o qué lo afecta.

## Cómo funciona

### Las capas de restricciones

Cuando un servicio falla con un error de recursos o de acceso, la causa está en alguna de
estas capas. Revisalas en orden:

| Capa | Qué restringe | Dónde se ve |
|---|---|---|
| Puertos | Dos procesos no pueden escuchar en la misma IP:puerto | `ss -tlnp` |
| Límites (rlimits) | Archivos abiertos, procesos, tamaño de core… por proceso | `/proc/<PID>/limits` |
| cgroups | CPU, memoria, cantidad de tareas por servicio | `systemctl show`, `systemd-cgtop` |
| Usuario y permisos | Qué archivos puede leer/escribir | `ls -l`, `namei -l /ruta` |
| Capabilities | Privilegios sueltos de root (por ejemplo, puertos < 1024) | `getpcaps <PID>` |
| Sandboxing de systemd | `ProtectSystem=`, `PrivateTmp=`, `ReadWritePaths=` | `systemctl cat` |
| SELinux (Alma) | Qué puede hacer un proceso según su etiqueta | `ausearch -m avc` |

### Límites de recursos (rlimits)

Cada proceso tiene, para cada recurso, un límite **soft** y uno **hard**:

- **soft**: el que se aplica. El proceso puede subirlo, hasta el hard.
- **hard**: el techo. Solo root puede subirlo.

Se heredan de padre a hijo. Los más comunes:

| Recurso | `ulimit` | systemd | `/proc/<PID>/limits` |
|---|---|---|---|
| Archivos abiertos | `-n` | `LimitNOFILE=` | `Max open files` |
| Procesos/hilos del usuario | `-u` | `LimitNPROC=` | `Max processes` |
| Tamaño de core dump | `-c` | `LimitCORE=` | `Max core file size` |
| Memoria bloqueada | `-l` | `LimitMEMLOCK=` | `Max locked memory` |

Cuando se supera `Max open files`, el programa recibe `EMFILE`: **"Too many open files"**.

**Dónde se fijan, según cómo arranca el proceso:**

| El proceso es… | Su límite viene de… |
|---|---|
| Un servicio de systemd | `Limit*=` de la unidad; si no tiene, `DefaultLimit*=` de `/etc/systemd/system.conf` |
| Una sesión de usuario (SSH, login) | PAM: `/etc/security/limits.conf` y `/etc/security/limits.d/` |
| Hijo de un shell | El shell (`ulimit`) |

**`/etc/security/limits.conf` no afecta a los servicios de systemd.** Es el error más
común: un servicio se configura en su unidad. (Los límites por usuario son de Users and
Groups.)

`LimitNOFILE=4096` fija soft y hard en 4096; `LimitNOFILE=1024:65536` los fija por
separado.

### Puertos

Un socket que escucha se identifica por **protocolo + IP + puerto**. `0.0.0.0:8080` (o
`*:8080`) ocupa el 8080 en todas las IPv4; `127.0.0.1:8080`, solo en loopback. Si un
programa no puede escuchar, el error es `EADDRINUSE`: **"Address already in use"**.

Los puertos menores a 1024 necesitan root o la capability `CAP_NET_BIND_SERVICE`.

### cgroups y control de recursos

systemd pone cada servicio en un cgroup y puede limitarlo:

| Directiva | Efecto |
|---|---|
| `CPUQuota=50%` | Como mucho media CPU (200 % = dos CPU completas) |
| `CPUWeight=` | Peso relativo cuando hay competencia (por defecto 100) |
| `MemoryMax=512M` | Límite duro; si lo supera, el OOM killer mata dentro del cgroup |
| `MemoryHigh=` | Límite blando: frena (reclama memoria) antes de matar |
| `TasksMax=` | Máximo de procesos/hilos del servicio |
| `IOWeight=`, `IOReadBandwidthMax=` | Disco |

## Comandos y archivos

### Puertos: quién escucha

```bash
ss -tlnp                          # TCP, escuchando, numérico, con proceso
ss -ulnp                          # UDP
ss -tlnp 'sport = :8080'          # solo el puerto 8080
ss -tnp state established         # conexiones abiertas
lsof -i :8080                     # procesos con el puerto abierto
lsof -nP -iTCP -sTCP:LISTEN       # todo lo que escucha en TCP
fuser -v 8080/tcp                 # PID que usa el puerto (paquete psmisc)
```

`ss -p` y `lsof` necesitan root para mostrar procesos de otros usuarios. Después, del PID a
la unidad: `systemctl status <PID>`.

Para liberar el puerto: detener la unidad que lo ocupa (`disable --now`), o cambiar el
puerto de uno de los dos (en su configuración o con un drop-in).

### Límites: leer

```bash
cat /proc/<PID>/limits                       # los límites reales de un proceso
prlimit -p <PID>                             # lo mismo, en tabla
prlimit -p <PID> --nofile                    # solo archivos abiertos
ls /proc/<PID>/fd | wc -l                    # cuántos tiene abiertos ahora
systemctl show app -p LimitNOFILE -p LimitNOFILESoft   # lo que dice la unidad
systemctl show -p DefaultLimitNOFILE         # el default de systemd para servicios
ulimit -n ; ulimit -Hn                       # soft y hard del shell actual
```

### Límites: cambiar

```bash
# Un servicio (persistente):
systemctl edit app            # [Service] LimitNOFILE=4096
systemctl restart app         # el límite se aplica al arrancar el proceso

# Un proceso en ejecución (temporal, se pierde al reiniciarlo):
prlimit -p <PID> --nofile=4096:8192

# El shell actual y sus hijos (temporal):
ulimit -n 4096
```

Después de cambiar la unidad, comprobá **en el proceso**, no solo en la unidad:
`cat /proc/$(systemctl show -p MainPID --value app)/limits`.

### cgroups

```bash
systemctl set-property app CPUQuota=50% MemoryMax=300M   # en caliente y persistente
systemctl show app -p CPUQuotaPerSecUSec -p MemoryMax -p TasksMax
systemctl status app          # muestra "Memory: … (max: …)" y "Tasks: … (limit: …)"
systemd-cgtop                 # consumo por cgroup en vivo
```

### Dependencias y orden

```bash
systemctl list-dependencies app              # de qué depende
systemctl list-dependencies --reverse app    # quién depende de app
systemctl show app -p After -p Requires -p Wants
```

### Permisos y sandboxing

```bash
namei -l /var/lib/app/data.db        # permisos de cada directorio de la ruta
sudo -u app cat /etc/app/conf        # probar el acceso como el usuario del servicio
systemctl cat app | grep -E 'Protect|Private|ReadWrite|ReadOnly'
systemd-analyze security app         # resumen del sandboxing (puntaje de exposición)
getpcaps <PID>                       # capabilities del proceso
```

Un servicio con `ProtectSystem=strict` ve todo el sistema de archivos como solo lectura,
salvo lo que liste `ReadWritePaths=`. El error es "Read-only file system" aunque el disco no
lo sea. `PrivateTmp=yes` le da su propio `/tmp`: los archivos que deja ahí no aparecen en el
`/tmp` del sistema.

Para escuchar en un puerto bajo sin correr como root:

```ini
[Service]
User=app
AmbientCapabilities=CAP_NET_BIND_SERVICE
```

### SELinux como restricción (Alma)

En Alma, un servicio puede tener permisos de archivo correctos y aun así recibir
"Permission denied", o no poder escuchar en un puerto que no es el habitual. SELinux
registra cada bloqueo:

```bash
getenforce                                   # Enforcing / Permissive / Disabled
ausearch -m avc -ts recent                   # bloqueos recientes
journalctl -t setroubleshoot                 # explicación (si setroubleshoot está instalado)
semanage port -l | grep http                 # puertos permitidos para cada tipo de servicio
semanage port -a -t http_port_t -p tcp 8090  # permitir a un servicio web usar el 8090
```

Si el puerto ya tiene otra etiqueta, `-a` falla con "already defined": se usa `-m` (modificar)
en lugar de `-a`. En Alma 9, por ejemplo, el 8081 ya es `transproxy_port_t`.

`semanage` viene en el paquete `policycoreutils-python-utils`, que no está instalado por
defecto. SELinux se ve a fondo en Operations Deployment.

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| `DefaultLimitNOFILE` (servicios) | soft 1024, hard 524288 | soft 1024, hard 524288 |
| `ulimit -n` de un shell | 1024 / hard 1048576 | 1024 / hard 524288 |
| MAC | AppArmor (perfiles por programa) | SELinux en Enforcing |
| Diagnóstico MAC | `aa-status`, `journalctl -k \| grep apparmor` | `ausearch -m avc`, `getenforce` |
| `semanage` | No aplica | Instalar `policycoreutils-python-utils` |
| `ss`, `lsof`, `fuser`, `prlimit` | Instalados | Instalados |

## Encontrarlo sin internet

- `man systemd.directives` → `/LimitNOFILE` → `systemd.exec(5)`.
- `man systemd.exec` → `/PROCESS PROPERTIES`: tabla de `Limit*=` con su equivalente en
  `ulimit` y la unidad de cada uno.
- `man systemd.resource-control` → `CPUQuota=`, `MemoryMax=`, `TasksMax=`.
- `man ss` → `/FILTER`: sintaxis de `sport = :8080`, `state established`.
- `/proc/<PID>/limits`: en Alma, `man 5 proc` → `/\/proc\/pid\/limits`; en Ubuntu tiene su
  propia página, `man proc_pid_limits`.
- `man 7 capabilities` → `/CAP_NET_BIND_SERVICE`.
- `apropos limit`: encuentra `prlimit(1)`, `limits.conf(5)`, `getrlimit(2)`.

## Persistencia

| Acción | ¿Persistente? |
|---|---|
| `Limit*=` en la unidad o en un drop-in | Sí (se aplica en el próximo arranque del servicio) |
| `prlimit -p` | No: muere con el proceso |
| `ulimit` | No: solo el shell actual y sus hijos |
| `systemctl set-property` | Sí (`--runtime` para que no) |
| `systemctl stop` del que ocupa el puerto | No: vuelve en el boot si está habilitado |
| `semanage port -a` | Sí |

## Errores típicos

- **Subir el límite en `limits.conf` para un servicio.** No tiene efecto: va en la unidad.
- **Cambiar la unidad y no reiniciar el servicio.** El proceso que corre conserva los
  límites con los que arrancó. `daemon-reload` + `restart`.
- **Comprobar solo la unidad.** `systemctl show` dice lo configurado; `/proc/<PID>/limits`,
  lo que tiene el proceso. Revisá los dos.
- **Matar al que ocupa el puerto sin deshabilitarlo.** Vuelve en el próximo boot (o en
  segundos, con `Restart=always`).
- **Confundir soft y hard.** Si piden el límite "soft", es la primera columna de
  `/proc/<PID>/limits`.
- **Abrir todo en vez de ajustar.** Desactivar SELinux o correr el servicio como root
  "arregla" el síntoma, pero no es lo que se pide y en el examen puede invalidar la tarea.

## Autoevaluación

<details>
<summary>1. Un servicio no arranca y el log dice "Address already in use". ¿Cómo encontrás al culpable?</summary>

`ss -tlnp 'sport = :<puerto>'` (o `lsof -i :<puerto>`) da el PID; `systemctl status <PID>`
da la unidad.
</details>

<details>
<summary>2. El log dice "Too many open files". ¿Qué mirás y qué cambiás?</summary>

`/proc/<PID>/limits` → `Max open files`. Se sube con `systemctl edit app` →
`[Service]` / `LimitNOFILE=<valor>` y `systemctl restart app`.
</details>

<details>
<summary>3. Pusiste <code>app soft nofile 8192</code> en <code>/etc/security/limits.conf</code> y el servicio sigue con 1024. ¿Por qué?</summary>

`limits.conf` lo aplica PAM a las sesiones de usuario. Los servicios los arranca systemd y
toman los límites de la unidad o de `DefaultLimitNOFILE`.
</details>

<details>
<summary>4. ¿Cómo hacés que <code>reportes.service</code> no use más de media CPU, de forma persistente?</summary>

`systemctl set-property reportes.service CPUQuota=50%`. Aplica en caliente y escribe un
drop-in. Alternativa: `systemctl edit` con `[Service]` / `CPUQuota=50%`.
</details>

<details>
<summary>5. Un servicio corre como <code>app</code> y no puede escuchar en el puerto 80. Sin hacerlo root, ¿qué opción hay?</summary>

`AmbientCapabilities=CAP_NET_BIND_SERVICE` en `[Service]`.
</details>

<details>
<summary>6. En Alma, httpd no arranca al cambiarle el puerto a 8090 y los permisos están bien. ¿Qué sospechás?</summary>

SELinux: el 8090 no está etiquetado como `http_port_t`. `ausearch -m avc -ts recent` lo
confirma; `semanage port -a -t http_port_t -p tcp 8090` lo permite (`-m` si el puerto ya
tenía otra etiqueta).
</details>

## Práctica

`make start S=ec-04`
