# 07 · Archivos, directorios y enlaces

**Competencia:** Create, delete, copy, and move files and directories · Create and manage hard and soft links
· **Escenario:** — · **man:** `cp(1)`, `mv(1)`, `rm(1)`, `mkdir(1)`, `ln(1)`, `stat(1)`, `ls(1)`, `readlink(1)`, `inode(7)`, `symlink(7)`

## Qué te pueden pedir

- Crear una estructura de directorios de un solo comando.
- Copiar un árbol **conservando** permisos, dueños y fechas.
- Mover o renombrar archivos, borrar directorios con contenido.
- Crear un hard link y un enlace simbólico, y explicar en qué se diferencian.
- Encontrar todos los nombres (hard links) de un mismo archivo, o arreglar un symlink roto.

## Cómo funciona

### Nombre, inodo y datos

Un archivo en Linux tiene tres partes:

| Parte | Qué guarda | Dónde |
|---|---|---|
| **Nombre** | Solo el nombre | Dentro del **directorio** que lo contiene (un directorio es una lista `nombre → nº de inodo`) |
| **Inodo** | Tipo, permisos, dueño, tamaño, fechas, **contador de links**, dónde están los bloques | Tabla de inodos del filesystem |
| **Datos** | El contenido | Bloques del disco |

El nombre **no** está en el inodo. Por eso un mismo inodo puede tener varios nombres, y por
eso `mv` dentro del mismo filesystem es instantáneo: solo cambia una entrada de directorio.

```bash
ls -li archivo        # la primera columna es el nº de inodo, la tercera el contador de links
stat archivo          # Inode:, Links:, Access/Modify/Change
```

### Hard link vs enlace simbólico

| | Hard link (`ln a b`) | Symlink (`ln -s a b`) |
|---|---|---|
| Qué es | **Otro nombre** para el mismo inodo | Un archivo **nuevo** cuyo contenido es una ruta |
| Inodo | El mismo que el original | Uno propio |
| Si se borra el original | Sigue funcionando: los datos viven mientras quede un nombre | Queda **roto** (*dangling*) |
| Entre filesystems | **No** (los nº de inodo son por filesystem) | Sí |
| A directorios | **No** (salvo `.` y `..`, que crea el sistema) | Sí |
| Permisos | Los del inodo (son el mismo archivo) | Siempre `lrwxrwxrwx`; cuentan los del destino |
| En `ls -l` | Contador de links > 1 | `l` al principio y `nombre -> destino` |

El contador de links de un **directorio** es `2 + nº de subdirectorios`: su nombre en el
padre, su propio `.` y el `..` de cada hijo.

Un archivo se borra de verdad cuando el contador llega a 0 **y** ningún proceso lo tiene
abierto (ver [05-disco.md](05-disco.md)).

### Symlinks relativos y absolutos

La ruta de un symlink se resuelve **desde el directorio donde está el symlink**, no desde
donde lo creaste:

```bash
cd /tmp
ln -s archivo.txt /opt/enlace       # /opt/enlace -> archivo.txt  → busca /opt/archivo.txt: ROTO
ln -s /tmp/archivo.txt /opt/enlace  # absoluto: funciona desde cualquier lado
ln -sr /tmp/archivo.txt /opt/enlace # -r: calcula la ruta relativa correcta (../tmp/archivo.txt)
```

Regla práctica: en el examen, **usá rutas absolutas** en `ln -s` salvo que pidan relativas.

## Comandos y archivos

### Crear

```bash
mkdir -p /srv/app/{logs,data,conf}     # -p: crea los padres y no falla si existe
mkdir -m 750 /srv/privado              # con permisos
touch archivo                          # crea vacío, o actualiza la fecha si existe
install -d -m 755 -o app -g app /srv/x # directorio con dueño y permisos en un paso
```

### Copiar

```bash
cp a b                     # copia (b es nuevo: dueño = vos, fechas = ahora)
cp -r dir/ destino/        # recursivo
cp -a dir/ destino/        # archivo: -r + conserva permisos, dueños, fechas, links y symlinks
cp -p a b                  # conserva modo, dueño y fechas (sin recursividad)
cp -i a b                  # pregunta antes de sobrescribir
cp -n a b                  # no sobrescribe nunca
cp -u a b                  # solo si a es más nuevo que b
cp -v ...                  # muestra lo que hace
cp a b c dir/              # varios archivos a un directorio (el último argumento)
```

**`dir` vs `dir/` en `cp -r`:** si el destino **existe**, `cp -r src dst` crea `dst/src`.
Si **no existe**, crea `dst` con el contenido de `src`. Para copiar *el contenido* a un
destino que ya existe: `cp -a src/. dst/`.

Para "copiá conservando todo" → **`cp -a`**. Para árboles grandes o remotos,
`rsync -a src/ dst/` (ahí la barra final sí importa: con `/` copia el contenido).

### Mover y renombrar

```bash
mv viejo nuevo             # renombrar
mv a b c dir/              # mover varios
mv -i / -n / -u / -v       # igual que cp
mv -t dir/ a b c           # destino primero (útil con xargs)
```

Dentro del mismo filesystem, `mv` no copia datos: cambia el nombre (el inodo es el mismo).
Entre filesystems copia y borra (inodo nuevo).

### Borrar

```bash
rm archivo
rm -i archivo              # pregunta
rm -r dir/                 # recursivo
rm -rf dir/                # sin preguntar ni avisar si no existe — mirá dos veces
rmdir dir/                 # solo si está vacío
rm -- -archivo-raro        # "--": lo que sigue no son opciones
rm ./-archivo-raro         # alternativa
```

### Enlaces

```bash
ln /data/original /data/hard            # hard link
ln -s /data/original /usr/local/bin/x   # symlink
ln -sf /nuevo/destino enlace            # reemplazar un symlink existente
ln -sfn /nuevo/dir enlace-a-dir         # -n: si enlace es symlink a dir, reemplazarlo (no entrar)

readlink enlace                         # destino tal como está escrito
readlink -f enlace                      # ruta final absoluta, resolviendo todo
ls -l enlace                            # x -> /data/original
stat -L enlace                          # stat del destino (sin -L: del enlace mismo)

find / -xdev -samefile /data/original   # todos los hard links de un archivo
find / -xdev -inum 1234567              # lo mismo, por nº de inodo
find /ruta -xtype l                     # symlinks rotos
find /ruta -type l -ls                  # todos los symlinks con su destino
```

`-xdev` porque los hard links solo pueden estar en el mismo filesystem.

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| Alias de root para `cp`/`mv`/`rm` | No | **Sí**: `cp -i`, `mv -i`, `rm -i` en `/root/.bashrc` |
| `/bin`, `/sbin`, `/lib` | Symlinks a `/usr/...` | Symlinks a `/usr/...` |
| Hard links a archivos de otro usuario | Bloqueado (`fs.protected_hardlinks=1`) | Bloqueado (`fs.protected_hardlinks=1`) |

En Alma, como root, `cp -f` **no** evita la pregunta porque el alias añade `-i` después.
Usá `\cp archivo destino` (la barra salta el alias) o `command cp`.

`fs.protected_hardlinks=1`: un usuario normal solo puede crear hard links a archivos de los
que es dueño o que puede leer y escribir. Root no tiene esa restricción.

## Encontrarlo sin internet

- `man ln` → `-s`, `-r`, `-f`, `-n`. La sección DESCRIPTION explica las cuatro formas de uso.
- `man cp` → `/-a, --archive` dice qué conserva (`-dR --preserve=all`).
- `man 7 symlink` → cómo se resuelven, qué comandos los siguen y cuáles no.
- `man 7 inode` → qué hay en un inodo.
- `info coreutils 'ln invocation'` → explicación larga con ejemplos.

## Persistencia

Todo lo de esta guía escribe en el disco: sobrevive al reboot. La excepción son los
archivos dentro de `/tmp` (en Ubuntu y Alma es un directorio normal en `/`, pero
`systemd-tmpfiles` lo limpia por antigüedad) y `/run` (tmpfs, se pierde siempre).

## Errores típicos

- **Symlink relativo creado desde otro directorio.** Queda roto. Usá rutas absolutas o
  `ln -sr`, y comprobalo con `ls -l` y `cat enlace`.
- **Orden de los argumentos de `ln`.** Es como `cp`: **primero el que existe**, después el
  nombre nuevo. `ln -s DESTINO NOMBRE_DEL_ENLACE`.
- **`cp -r` cuando pedían conservar permisos/dueños.** Es `cp -a`.
- **Hard link entre filesystems** → `Invalid cross-device link`. Hace falta un symlink.
- **Hard link a un directorio** → `hard link not allowed for directory`.
- **`ln -s` sobre un symlink a directorio sin `-n`.** Crea el enlace *dentro* del directorio
  apuntado.
- **`cp -r src dst` con `dst` existente.** Termina en `dst/src`. Revisá con `ls`.

## Autoevaluación

<details>
<summary>1. Creás <code>ln /data/a /data/b</code> y borrás <code>/data/a</code>. ¿Qué pasa con <code>/data/b</code>?</summary>

Nada: sigue teniendo el contenido. `a` y `b` eran dos nombres del mismo inodo; borrar uno
baja el contador de links de 2 a 1. Con un symlink, `b` quedaría roto.
</details>

<details>
<summary>2. ¿Cómo encontrás todos los nombres de un archivo que tiene 3 links?</summary>

`find <punto de montaje> -xdev -samefile /ruta/al/archivo` (o `-inum` con el inodo de
`ls -i`). Hay que buscar en el filesystem donde está, porque los hard links no cruzan
filesystems.
</details>

<details>
<summary>3. <code>ln /etc/hosts /home/hosts</code> falla con "Invalid cross-device link". ¿Por qué y qué hacés?</summary>

`/home` es otro filesystem; los hard links no pueden cruzarlos. Usá `ln -s /etc/hosts
/home/hosts`.
</details>

<details>
<summary>4. Tenés que copiar <code>/srv/web</code> a <code>/backup/web</code> conservando dueños, permisos y fechas. ¿Qué comando?</summary>

`cp -a /srv/web /backup/` (o `cp -a /srv/web/. /backup/web/` si `/backup/web` ya existe).
Comprobalo con `ls -l` o `stat` en los dos lados.
</details>

<details>
<summary>5. ¿Cómo listás los symlinks rotos de <code>/opt</code>?</summary>

`find /opt -xtype l`. `-type l` encuentra todos los symlinks; `-xtype l` los que, al
seguirlos, siguen siendo un enlace, o sea, los que no llevan a ningún lado.
</details>

<details>
<summary>6. ¿Por qué un directorio recién creado tiene contador de links 2?</summary>

Uno por su nombre en el directorio padre y otro por su propia entrada `.`. Cada
subdirectorio suma uno más (su `..`).
</details>
