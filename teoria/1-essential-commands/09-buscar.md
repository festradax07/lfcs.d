# 09 · Buscar archivos

**Competencia:** Search for files · **Escenario:** —
· **man:** `find(1)`, `locate(1)`, `updatedb(8)`, `xargs(1)`, `which(1)`, `whereis(1)`, `type` (`help type`)

## Qué te pueden pedir

- Encontrar archivos por nombre, tamaño, dueño, permisos o fecha de modificación.
- Guardar la lista de resultados en un archivo (con un formato concreto).
- Actuar sobre lo encontrado: copiar, borrar, cambiar permisos.
- Encontrar dónde está un comando o a qué paquete pertenece.

Las tareas del examen suelen combinar varios criterios: *"archivos de más de 1 MB en
`/var/log`, del usuario `syslog`, modificados en los últimos 7 días; guardá sus rutas en
`/opt/resultado.txt`"*.

## Cómo funciona

### find recorre el disco en el momento

`find` recorre el árbol **ahora**, aplicando una expresión a cada archivo de izquierda a
derecha. Es exacto y lento. `locate` consulta una **base de datos** que arma `updatedb`
(normalmente una vez por día): es instantáneo pero puede estar desactualizado y no ve
archivos creados después.

```
find [dónde] [opciones globales] [expresión: tests, operadores y acciones]
```

Si no hay acción, se asume `-print`. Si no hay "dónde", se asume `.`.

### Los tests se combinan con AND implícito

```bash
find /var -type f -name '*.log' -size +1M       # los tres a la vez
find /var \( -name '*.log' -o -name '*.gz' \) -type f   # OR: hacen falta paréntesis
find /var -type f ! -name '*.gz'                 # NOT
```

Los paréntesis van **escapados** y con espacios: `\(` ... `\)`. Sin ellos, `-o` tiene menor
precedencia que el AND implícito y la acción solo se aplica al último término.

### Números: +, - y nada

En `-size`, `-mtime`, `-mmin`, `-links`, etc.:

| Forma | Significa |
|---|---|
| `+N` | Más que N |
| `-N` | Menos que N |
| `N` | Exactamente N |

**`-size` redondea hacia arriba en la unidad pedida.** `-size -1M` significa "0 MiB
redondeados", o sea, archivos vacíos. Para "menos de 1 MB" usá `-size -1024k`.

| Sufijo | Unidad |
|---|---|
| `c` | Bytes |
| `k` | KiB (1024 bytes) |
| `M` | MiB |
| `G` | GiB |
| (sin sufijo) | Bloques de 512 bytes — casi nunca es lo que querés |

**`-mtime` cuenta días enteros de 24 h**, descartando la fracción: un archivo de hace 7,9
días tiene "7 días". Por eso `-mtime +7` es "**8 días o más**", no "más de 7". `-mtime -7`
es "en los últimos 7 días". Para precisión, `-mmin` (minutos) o `-newermt '2026-12-01'`.

| Fecha | Qué cambia | Test |
|---|---|---|
| `mtime` (modify) | El **contenido** | `-mtime`, `-mmin`, `-newer` |
| `ctime` (change) | El **inodo**: permisos, dueño, links (y el contenido) | `-ctime`, `-cmin` |
| `atime` (access) | Lectura (con `relatime`, no siempre se actualiza) | `-atime`, `-amin` |

`ctime` **no** es la fecha de creación.

## Comandos y archivos

### Tests más usados

```bash
find / -name 'passwd'                # nombre exacto (comodines con comillas)
find / -iname '*.CONF'               # sin distinguir mayúsculas
find / -path '*/conf.d/*'            # sobre la ruta completa
find / -regex '.*/[0-9]+\.log' -regextype posix-extended
find / -type f | d | l               # archivo, directorio, symlink
find / -size +100M                   # más de 100 MiB
find / -size 0   /   -empty          # vacíos
find / -user ana   -group dev   -uid 1001
find / -nouser   -nogroup            # huérfanos
find / -perm 644                     # exactamente
find / -perm -u=x,g=x                # al menos esos bits (= -perm -110)
find / -perm /o=w                    # alguno de esos bits
find / -mtime -1   -mmin -30   -newer referencia
find / -newermt '2026-12-01' ! -newermt '2026-12-15'   # entre dos fechas
find / -maxdepth 2 -mindepth 1       # profundidad (van antes de los tests)
find / -xdev                         # no cruzar a otros filesystems
find / -samefile x   -inum N         # hard links
find / -xtype l                      # symlinks rotos
```

### Acciones

```bash
find ... -print                       # una ruta por línea (por defecto)
find ... -ls                          # como ls -dils
find ... -printf '%p %s %u\n'         # formato propio: ruta, tamaño, dueño
find ... -delete                      # borrar (implica -depth; ponela AL FINAL)
find ... -exec chmod 640 {} \;        # un proceso por archivo
find ... -exec chmod 640 {} +         # un proceso para muchos archivos: más rápido
find ... -ok rm {} \;                 # como -exec, pero pregunta
find ... -exec cp {} /backup/ \;      # {} es cada archivo encontrado
find ... -quit                        # parar en el primero
```

Formatos de `-printf` útiles: `%p` ruta, `%f` nombre, `%h` directorio, `%s` tamaño en
bytes, `%u`/`%g` dueño/grupo, `%m` permisos en octal, `%TY-%Tm-%Td` fecha de modificación.

**Peligro con `-delete`:** si la ponés antes de los tests, borra todo lo que recorre.
Primero corré el comando **sin** `-delete` para ver la lista.

### Con xargs

```bash
find /var/log -name '*.gz' -print0 | xargs -0 rm -f      # seguro con espacios en nombres
find . -type f -name '*.txt' | xargs grep -l 'error'
find . -name '*.c' -print0 | xargs -0 -I{} cp {} /tmp/src/
```

`-print0` y `xargs -0` separan con el byte nulo: cualquier nombre (con espacios, saltos de
línea) se maneja bien.

### Guardar resultados (lo que suele pedir el examen)

```bash
find /etc -type f -size +10k > /opt/resultado.txt 2>/dev/null   # descartar "Permission denied"
find /home -user ana -type f -exec cp --parents {} /opt/ana/ \;  # copiar manteniendo la ruta
find /srv -type f -perm -o+w -printf '%m %p\n' | sort > /opt/w.txt
```

Revisá qué formato piden: ¿ruta completa o solo nombre? ¿una por línea? ¿ordenado?

### locate

```bash
updatedb                     # actualizar la base (como root)
locate sshd_config
locate -i '*.CONF'           # sin distinguir mayúsculas
locate -b '\passwd'          # solo el nombre base, exacto
locate -c '*.log'            # contar
```

### ¿Dónde está un comando?

```bash
type ls              # alias, función, interno o ruta (lo que realmente ejecuta la shell)
which -a python3     # rutas en $PATH
whereis sshd         # binario, fuentes y páginas man
command -v vim       # portable, para scripts
dpkg -S /usr/bin/ls          # Ubuntu: qué paquete instaló este archivo
rpm -qf /usr/bin/ls          # Alma
```

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| `find` | GNU findutils 4.9 | GNU findutils 4.8 |
| `locate` | **No instalado**: `apt install plocate` | **No instalado**: `dnf install mlocate` |
| Actualización de la base | Timer `plocate-updatedb.timer` | Timer `mlocate-updatedb.timer` |
| Archivo → paquete | `dpkg -S /ruta` | `rpm -qf /ruta` |
| Paquete que tendría un archivo | `apt-file search` (instalar `apt-file`) | `dnf provides '*/archivo'` |

Recién instalado, `locate` no encuentra nada hasta que corrés `updatedb`. En el examen,
**preferí `find`**: no depende de nada.

## Encontrarlo sin internet

- `man find` → `/EXAMPLES` al final: tiene casos combinados con `-perm`, `-exec`, `-newer`.
- `man find` → `/^ *-size` explica el redondeo; `/^ *-mtime` el de los días.
- `man find` → `/^ *-printf` lista todos los `%` de formato.
- `man xargs` → `-0`, `-I`, `-n`.
- `info find` → manual largo, con un capítulo de "Common Tasks".

## Persistencia

`find` no cambia nada salvo con `-delete`/`-exec`. La base de `locate` está en
`/var/lib/plocate/` (Ubuntu) o `/var/lib/mlocate/` (Alma) y persiste.

## Errores típicos

- **Comodines sin comillas**: `find . -name *.log` lo expande la shell antes; si hay un
  `.log` en el directorio actual, buscás solo ese nombre. Siempre `'*.log'`.
- **`-size -1M`** para "menos de 1 MB": solo encuentra vacíos. Usá `k` o `c`.
- **`-o` sin paréntesis** con `-exec`: la acción solo se aplica a la segunda condición.
- **`-delete` antes de los tests**.
- **`-maxdepth` después de los tests**: funciona pero avisa; ponelo primero.
- **`2>&1 > archivo` o `&> archivo`** al guardar resultados: los "Permission denied" (que van
  a stderr) terminan dentro del archivo. Usá `> archivo 2>/dev/null`.
- **Buscar en `/` sin `-xdev`** y meterse en `/proc`, `/sys` o montajes de red.

## Autoevaluación

<details>
<summary>1. Archivos de <code>/var</code> de más de 5 MB modificados en las últimas 48 horas, con su tamaño, en <code>/opt/grandes.txt</code>.</summary>

`find /var -type f -size +5M -mmin -2880 -printf '%s %p\n' > /opt/grandes.txt` (o
`-mtime -2`).
</details>

<details>
<summary>2. ¿Por qué <code>find / -size -1M</code> no muestra un archivo de 300 KB?</summary>

`-size` redondea hacia arriba a la unidad pedida: 300 KB son "1 MiB", que no es menor que
1. Hay que usar `-size -1024k`.
</details>

<details>
<summary>3. Cambiar a <code>640</code> todos los <code>.conf</code> de <code>/etc/app</code>, de forma eficiente.</summary>

`find /etc/app -type f -name '*.conf' -exec chmod 640 {} +`.
</details>

<details>
<summary>4. Archivos de <code>/home</code> cuyo dueño fue borrado.</summary>

`find /home -nouser` (y `-nogroup` para el grupo).
</details>

<details>
<summary>5. ¿Qué diferencia hay entre <code>-perm -644</code> y <code>-perm /644</code>?</summary>

`-644`: tiene **al menos** todos esos bits. `/644`: tiene **alguno** de ellos.
</details>

<details>
<summary>6. Creaste un archivo y <code>locate</code> no lo encuentra. ¿Por qué?</summary>

`locate` usa la base de `updatedb`, que todavía no lo incluye. Corré `updatedb` o usá
`find`.
</details>
