# 08 · Permisos de archivos: estándar, SUID, SGID y sticky bit

**Competencia:** List, set, and change standard file permissions · **Escenario:** —
· **man:** `chmod(1)`, `chown(1)`, `chgrp(1)`, `umask` (`help umask`), `stat(1)`, `ls(1)`, `inode(7)`, `path_resolution(7)`

## Qué te pueden pedir

- Dejar un archivo o un árbol con ciertos permisos (en octal o simbólico).
- Cambiar dueño y grupo, recursivamente.
- Crear un directorio compartido donde los archivos nuevos hereden el grupo (**SGID**) y
  nadie pueda borrar lo de otro (**sticky**).
- Encontrar archivos con SUID/SGID, o con permisos demasiado abiertos.
- Explicar por qué un usuario no puede entrar a un directorio o borrar un archivo.
- Cambiar la `umask` por defecto.

## Cómo funciona

### Las tres clases y los tres permisos

```
-rwxr-x---  1 ana  dev  1024 dic 21 10:00 script.sh
│└┬┘└┬┘└┬┘
│ │  │  └── otros (o)
│ │  └───── grupo (g)  → dev
│ └──────── dueño (u)  → ana
└────────── tipo: - archivo, d directorio, l symlink, c/b dispositivo, p fifo, s socket
```

El kernel mira **una sola clase**, la primera que coincide: si sos el dueño, solo cuentan
los permisos de dueño (aunque el grupo tenga más). Si no, si estás en el grupo, los de
grupo. Si no, los de otros. Root se salta las comprobaciones de lectura/escritura (para
ejecutar necesita que al menos una `x` esté puesta).

### r, w, x no significan lo mismo en un directorio

| | En un archivo | En un directorio |
|---|---|---|
| `r` (4) | Leer el contenido | **Listar** los nombres (`ls`) |
| `w` (2) | Modificar el contenido | **Crear, borrar y renombrar** entradas (necesita también `x`) |
| `x` (1) | Ejecutarlo | **Entrar** (`cd`) y acceder a lo que hay adentro por nombre |

Consecuencias que se preguntan:

- **Borrar un archivo depende del directorio, no del archivo.** Con `w`+`x` en el
  directorio se puede borrar un archivo ajeno de solo lectura (salvo sticky bit).
- Para llegar a `/a/b/c.txt` hace falta `x` en `/`, `/a` y `/a/b`. `namei -l /a/b/c.txt`
  muestra los permisos de cada tramo.
- `r` sin `x` en un directorio: `ls` muestra los nombres pero no se puede abrir nada.
- `x` sin `r`: se puede abrir un archivo si sabés su nombre, pero no listar.

### Octal

Cada clase es la suma de `r=4`, `w=2`, `x=1`:

| Octal | Permisos | Uso típico |
|---|---|---|
| `755` | `rwxr-xr-x` | Directorios, scripts, binarios |
| `644` | `rw-r--r--` | Archivos normales |
| `750` / `640` | Sin acceso para otros | Datos de una aplicación |
| `700` / `600` | Solo el dueño | `~/.ssh`, claves privadas |
| `775` / `664` | Grupo puede escribir | Directorios de equipo |

### umask

La `umask` dice qué bits **se quitan** al crear algo. El punto de partida es `666` para
archivos y `777` para directorios (los archivos nunca nacen con `x`).

| umask | Archivo nuevo | Directorio nuevo |
|---|---|---|
| `022` | `644` | `755` |
| `002` | `664` | `775` |
| `027` | `640` | `750` |
| `077` | `600` | `700` |

No es una resta: es "quitar bits". `666` con umask `033` da `644`, no `633`.

### Permisos especiales

Un cuarto dígito octal, **delante** de los otros tres:

| Bit | Octal | En un archivo ejecutable | En un directorio | En `ls -l` |
|---|---|---|---|---|
| **SUID** | `4000` | Corre con el **UID del dueño** del archivo | (sin efecto en Linux) | `s` en la `x` del dueño: `rwsr-xr-x` |
| **SGID** | `2000` | Corre con el **GID del grupo** del archivo | Los archivos nuevos **heredan el grupo** del directorio; los subdirectorios nuevos heredan también el SGID | `s` en la `x` del grupo: `rwxr-sr-x` |
| **Sticky** | `1000` | (sin efecto) | Solo el **dueño del archivo**, el dueño del directorio o root pueden borrar/renombrar | `t` en la `x` de otros: `rwxrwxrwt` |

**Mayúscula = el bit está pero falta la `x` debajo:** `rwSr--r--` (SUID sin ejecución,
inútil), `rwxr-Sr--`, `rwxr-xr-T`. Si ves una `S` o `T`, probablemente falta un `chmod +x`.

Ejemplos reales:

```bash
ls -l /usr/bin/passwd    # -rwsr-xr-x root root   → escribe /etc/shadow como root
ls -ld /tmp              # drwxrwxrwt             → todos escriben, nadie borra lo ajeno
```

El kernel **ignora el SUID en scripts** (`#!/bin/bash`): solo funciona en binarios.

## Comandos y archivos

### Ver

```bash
ls -l archivo            ls -ld directorio        # -d: el directorio, no su contenido
stat -c '%a %A %U:%G %n' archivo                 # 755 -rwxr-xr-x root:root archivo
namei -l /ruta/completa                          # permisos de cada componente de la ruta
id usuario                                       # UID, grupo principal y grupos
```

### chmod

```bash
chmod 640 archivo
chmod u+x,g-w,o= archivo         # simbólico: u g o a, + - =, r w x s t X
chmod -R g+rwX /srv/equipo       # X: x solo a directorios (y a archivos que ya tenían alguna x)
chmod --reference=modelo destino # copiar permisos de otro archivo

chmod u+s /usr/local/bin/x       # SUID     = chmod 4755
chmod g+s /srv/equipo            # SGID     = chmod 2775
chmod +t  /srv/subidas           # sticky   = chmod 1777
chmod 3770 /srv/equipo           # SGID + sticky + rwxrwx---
chmod u-s,g-s archivo            # quitar
```

**Ojo con `chmod -R 755`** en un árbol: deja todos los archivos ejecutables. Para
"directorios 755 y archivos 644":

```bash
find /srv/web -type d -exec chmod 755 {} +
find /srv/web -type f -exec chmod 644 {} +
# o, en un paso: chmod -R u=rwX,go=rX /srv/web
```

**Ojo al quitar el SGID de un directorio en octal:** `chmod 755` sobre un directorio con
SGID **no** lo quita en GNU coreutils (los bits especiales de directorios se conservan si
no los nombrás). Usá `chmod g-s dir` o `chmod 00755 dir`.

### chown y chgrp

```bash
chown ana archivo
chown ana:dev archivo            # dueño y grupo
chown :dev archivo               # solo grupo (= chgrp dev archivo)
chown ana: archivo               # dueño ana, grupo = grupo principal de ana
chown -R app:app /srv/app
chown --reference=modelo destino
```

Solo root puede cambiar el dueño. Un usuario puede cambiar el grupo de sus archivos a un
grupo al que pertenezca. **`chown` quita el SUID/SGID** de un ejecutable (por seguridad):
poné los bits especiales después del `chown`.

### umask

```bash
umask                  # 0022
umask -S               # u=rwx,g=rx,o=rx
umask 027              # solo para esta shell
```

Persistente: para un usuario, `umask 027` en `~/.bashrc`; para todos, en
`/etc/profile.d/umask.sh` o `UMASK` en `/etc/login.defs` (lo aplica `pam_umask`). Para un
**servicio**, `UMask=0027` en la unidad (ver [02-servicios.md](02-servicios.md)).

### Directorio compartido de un grupo (receta típica)

```bash
groupadd dev
mkdir /srv/dev
chown root:dev /srv/dev
chmod 2770 /srv/dev               # SGID: todo lo nuevo queda con grupo dev
# + sticky si nadie debe borrar lo ajeno:  chmod 3770 /srv/dev
usermod -aG dev ana               # la sesión de ana necesita volver a entrar (o newgrp dev)
```

### Buscar por permisos

```bash
find / -xdev -perm -4000 -type f          # con SUID
find / -xdev -perm -2000 -type f          # con SGID
find / -xdev -perm /6000 -type f          # SUID o SGID
find /srv -perm -o+w ! -type l            # escribibles por otros
find /srv -type d -perm -1000             # directorios con sticky
find /home -nouser -o -nogroup            # dueño o grupo que ya no existen
```

`-perm -MODO`: tiene **todos** esos bits. `-perm /MODO`: tiene **alguno**. `-perm MODO`:
exactamente esos (rara vez sirve). Más en [09-buscar.md](09-buscar.md).

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| umask de root | `0022` | `0022` |
| umask de un usuario normal | `0002` (`pam_umask` + `USERGROUPS_ENAB yes`) | `0022` |
| `/usr/bin/sudo` | `4755` (`rwsr-xr-x`) | `4111` (`---s--x--x`) |
| `crontab`, `chage` | SGID con grupo `crontab` / `shadow` | SUID root |
| Punto al final de `ls -l` | No | Sí (`-rw-r--r--.`): hay contexto SELinux |
| `getfacl`/`setfacl` | **No instalados** (`apt install acl`) | Instalados |

El `.` o el `+` después de los permisos en `ls -l`: `.` = contexto SELinux; `+` = tiene
ACL (`getfacl archivo`). Las ACL se ven en Users and Groups.

## Encontrarlo sin internet

- `man chmod` → `/SETUID AND SETGID BITS` y `/RESTRICTED DELETION FLAG` (sticky). Explica
  también la regla de los bits especiales de directorios en octal.
- `man chmod` → `/X` en la descripción del modo simbólico.
- `man find` → `/-perm mode` tiene ejemplos de `-` y `/`.
- `help umask` (es un comando interno de bash; `man umask` puede no existir).
- `man 7 path_resolution` → por qué hace falta `x` en cada directorio.
- `stat --help` → los formatos `%a`, `%A`, `%U`, `%G`.

## Persistencia

Permisos, dueños y bits especiales se guardan en el inodo: sobreviven al reboot. Lo que
**no** persiste es `umask` puesta a mano y el `newgrp`/grupo nuevo de una sesión abierta.

## Errores típicos

- **`chmod -R 755` sobre archivos de datos.** Usá `X` o `find -type d/-type f`.
- **SUID/SGID con mayúscula (`S`).** Falta la `x`.
- **Esperar que SUID funcione en un script.** Linux lo ignora.
- **Poner SGID y después `chown`.** El `chown` puede borrar el bit en ejecutables. Orden:
  `chown`, después `chmod`.
- **Pensar que el permiso del archivo protege contra el borrado.** Lo que cuenta es `w` en
  el directorio (y el sticky bit).
- **Directorio sin `x`.** `chmod 644 dir` deja a todos sin poder entrar.
- **`usermod -aG` y probar en la misma sesión.** Los grupos se cargan al iniciar sesión.

## Autoevaluación

<details>
<summary>1. ¿Qué permisos tiene un archivo nuevo con umask <code>027</code>? ¿Y un directorio?</summary>

Archivo `640` (`rw-r-----`), directorio `750` (`rwxr-x---`).
</details>

<details>
<summary>2. <code>ls -ld /srv/x</code> muestra <code>drwxrwsr-T</code>. ¿Qué tiene?</summary>

SGID (`s` en el grupo, con `x`) y sticky bit **sin** `x` para otros (`T`). En octal:
`3774`.
</details>

<details>
<summary>3. Un usuario es dueño de un archivo con <code>---rwxrwx</code>. ¿Puede leerlo?</summary>

No. El kernel usa solo la clase de dueño, que no tiene permisos. Aunque esté en el grupo.
Pero puede hacer `chmod u+r` porque es el dueño.
</details>

<details>
<summary>4. Tenés que crear <code>/srv/proyectos</code> para el grupo <code>dev</code>: que los archivos nuevos sean del grupo <code>dev</code> y que nadie borre los de otro. ¿Qué hacés?</summary>

`chown root:dev /srv/proyectos` y `chmod 3770 /srv/proyectos` (SGID `2000` + sticky
`1000` + `770`). Comprobalo creando un archivo como miembro del grupo: `ls -l` debe mostrar
grupo `dev`.
</details>

<details>
<summary>5. ¿Cómo listás los ejecutables con SUID del filesystem raíz?</summary>

`find / -xdev -type f -perm -4000` (agregá `-ls` para ver dueño y permisos).
</details>

<details>
<summary>6. Un usuario tiene <code>rw</code> sobre <code>/data/a/b/f.txt</code> pero recibe "Permission denied". ¿Qué revisás?</summary>

La `x` en cada directorio del camino: `namei -l /data/a/b/f.txt`. Después, que esté en el
grupo (con una sesión nueva) y, en Alma, SELinux.
</details>
