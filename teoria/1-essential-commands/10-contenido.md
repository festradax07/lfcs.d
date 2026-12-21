# 10 · Comparar y manipular contenido · pagers y vi

**Competencia:** Compare and manipulate file content · **Escenario:** —
· **man:** `diff(1)`, `cmp(1)`, `comm(1)`, `sort(1)`, `uniq(1)`, `cut(1)`, `tr(1)`, `sed(1)`, `wc(1)`, `head(1)`, `tail(1)`, `tee(1)`, `paste(1)`, `less(1)`, `vim(1)`

## Qué te pueden pedir

- Decir qué líneas cambiaron entre dos versiones de un archivo de configuración.
- Extraer una columna de un archivo (`/etc/passwd`, un CSV, un log).
- Ordenar, quitar duplicados, contar ocurrencias.
- Reemplazar un texto en un archivo sin abrir un editor.
- Guardar las primeras/últimas N líneas, o un rango de líneas, en otro archivo.
- Editar un archivo con `vi` (siempre está, aunque no haya otro editor).

## Cómo funciona

Casi todos estos comandos son **filtros**: leen de un archivo o de la entrada estándar,
escriben en la salida estándar y no tocan el original. Se encadenan con `|`:

```bash
cut -d: -f7 /etc/passwd | sort | uniq -c | sort -rn     # cuántos usuarios usan cada shell
```

Redirecciones que se usan con ellos:

| | Hace |
|---|---|
| `> f` | Escribe stdout en `f` (lo vacía antes) |
| `>> f` | Agrega al final |
| `2> f` | stderr a `f` |
| `&> f` / `> f 2>&1` | stdout y stderr a `f` |
| `< f` | `f` como entrada |
| `\| tee f` | Muestra **y** guarda (`tee -a`: agrega) |
| `\| sudo tee f` | Escribir en un archivo de root desde una tubería (`sudo cmd > f` no sirve: la redirección la hace tu shell) |

**Nunca `sort f > f`:** la shell vacía `f` antes de que `sort` lo lea. Usá `sort -o f f`,
`sed -i`, o un archivo temporal.

## Comandos y archivos

### Comparar

```bash
diff a b                  # formato normal: 3c3, 5a6, 7d6 + líneas con < (a) y > (b)
diff -u a b               # formato unificado: --- a, +++ b, líneas con - y +  (el más legible)
diff -y a b               # lado a lado (= sdiff)
diff -q a b               # solo dice si difieren
diff -r dir1 dir2         # recursivo; con -q, solo qué archivos difieren
diff -i / -w / -B         # ignorar mayúsculas / espacios / líneas en blanco
diff -u viejo nuevo > cambio.patch ; patch viejo < cambio.patch   # aplicar un parche

cmp a b                   # byte a byte; dice el primer byte distinto (sirve para binarios)
comm f1 f2                # 3 columnas: solo en f1 | solo en f2 | en ambos (archivos ORDENADOS)
comm -12 f1 f2            # solo las líneas comunes
comm -23 f1 f2            # solo en f1
sha256sum a b             # ¿son idénticos? mismo hash = mismo contenido
```

Códigos de salida (útiles en scripts): `diff` y `cmp` devuelven **0 si son iguales**, 1 si
difieren, 2 si hubo un error.

Leer `diff` normal: `3c3` = "la línea 3 de a **c**ambia por la 3 de b"; `5a6` = "después
de la 5 de a se **a**grega la 6 de b"; `7d6` = "la 7 de a se **d**elimina".

### Ver partes

```bash
head -n 20 f              tail -n 20 f            # primeras / últimas 20 (10 por defecto)
head -n -5 f              # todas menos las últimas 5
tail -n +5 f              # desde la línea 5 hasta el final
tail -f /var/log/x.log    # en vivo; -F sigue al archivo aunque lo roten
sed -n '10,20p' f         # líneas 10 a 20
wc -l f                   # líneas   (-w palabras, -c bytes, -m caracteres)
cat -n f   nl f           # con número de línea
cat -A f                  # muestra tabs (^I), fines de línea ($), caracteres raros
tac f                     # al revés (última línea primero)
rev f                     # cada línea al revés
```

### Columnas

```bash
cut -d: -f1,7 /etc/passwd         # campos 1 y 7, separador ":"
cut -d, -f2- datos.csv            # del campo 2 al final
cut -c1-8 f                       # caracteres 1 a 8
awk -F: '{print $1, $7}' /etc/passwd      # cuando el separador son espacios variables, awk
awk -F: '$3 >= 1000 {print $1}' /etc/passwd   # filtrar por valor
paste a b                         # une línea a línea con tab
paste -sd, f                      # todas las líneas de f en una, separadas por ","
column -t -s: /etc/passwd         # alinear en tabla
```

`cut` trata cada separador como uno: con varios espacios seguidos, los campos quedan
vacíos. Para salida de comandos (`ps`, `df`, `ls -l`) usá `awk '{print $N}'`.

### Ordenar y contar

```bash
sort f                    # alfabético
sort -n f                 # numérico       -h: tamaños humanos (1K, 2M)   -r: al revés
sort -t: -k3,3n /etc/passwd   # por el 3er campo, numérico
sort -u f                 # ordena y quita duplicados
sort -o f f               # ordenar el archivo en el lugar
uniq f                    # quita duplicados CONSECUTIVOS: ordená antes
uniq -c                   # cuenta    -d: solo repetidos    -u: solo únicos
sort f | uniq -c | sort -rn | head    # el "top N" clásico
```

### Transformar

```bash
tr 'a-z' 'A-Z' < f        # mayúsculas (tr solo lee stdin)
tr -d '\r' < win.txt > unix.txt   # quitar fin de línea de Windows
tr -s ' ' < f             # comprimir espacios repetidos
tr ':' '\n' <<< "$PATH"   # un directorio por línea

sed 's/viejo/nuevo/' f    # primera ocurrencia de cada línea, a stdout
sed 's/viejo/nuevo/g' f   # todas
sed -i 's/viejo/nuevo/g' f        # en el lugar
sed -i.bak 's/a/b/g' f            # en el lugar, guardando f.bak
sed -i 's|/usr/local|/opt|g' f    # otro delimitador cuando hay "/"
sed '/^#/d' f             # borrar líneas que empiezan con #
sed '/^$/d' f             # borrar líneas vacías
sed -n '/inicio/,/fin/p' f        # imprimir desde un patrón hasta otro
sed '3i\texto' f          # insertar antes de la línea 3   (a: después; c: reemplazar)
sed -E 's/([0-9]+)-([0-9]+)/\2-\1/' f   # ERE y grupos (ver 11-grep-regex.md)
```

Regla con `sed -i`: probalo **sin** `-i` primero y mirá la salida.

### Pagers: less y more

`less` es el pager que usan `man`, `journalctl` y `systemctl`. Lo importante:

| Tecla | Hace |
|---|---|
| `Espacio` / `b` | Página siguiente / anterior |
| `g` / `G` | Principio / final |
| `/texto` · `?texto` | Buscar hacia adelante / atrás |
| `n` · `N` | Siguiente / anterior coincidencia |
| `&patrón` | Mostrar solo las líneas que coinciden |
| `F` | Seguir el archivo (como `tail -f`); `Ctrl-C` para salir del modo |
| `-N` (escrito adentro) | Activar/desactivar números de línea |
| `-S` | Cortar líneas largas en vez de partirlas |
| `v` | Abrir el archivo en el editor |
| `h` · `q` | Ayuda · salir |

```bash
less +F /var/log/syslog   # abrir ya siguiendo el final
less -N f                 # con números de línea
journalctl --no-pager     # sin pager (para redirigir o copiar)
```

`more` solo avanza (y en versiones nuevas, retrocede con `b`); `less` hace todo lo que
`more` y más. Si `man` abre un pager raro: `export MANPAGER=less`.

### vi / vim

Es el editor que vas a encontrar en **cualquier** máquina. Tiene modos:

| Modo | Para qué | Se entra con | Se sale con |
|---|---|---|---|
| **Normal** | Moverse, borrar, copiar, pegar | `Esc` | — |
| **Inserción** | Escribir texto | `i` `a` `o` `O` `I` `A` | `Esc` |
| **Línea de comandos** | Guardar, salir, buscar y reemplazar | `:` | `Enter` o `Esc` |
| **Visual** | Seleccionar | `v` (caracteres), `V` (líneas) | `Esc` |

Lo mínimo para el examen:

```text
i  a  o  O        insertar antes / después del cursor / línea nueva abajo / arriba
Esc               volver a modo normal (ante la duda, Esc)
:w   :q   :wq   :x   ZZ      guardar / salir / guardar y salir
:q!               salir sin guardar
:w !sudo tee %    guardar un archivo abierto sin sudo (y después :q!)

h j k l           ← ↓ ↑ →   (las flechas también funcionan)
w  b  0  $        palabra siguiente / anterior / inicio / fin de línea
gg  G  :42  42G   principio / final / línea 42
x   dd   5dd   D  borrar caracter / línea / 5 líneas / hasta el fin de línea
yy  5yy  p  P     copiar línea / 5 líneas / pegar abajo / arriba
cw  cc            cambiar palabra / línea (borra y entra en inserción)
u   Ctrl-r   .    deshacer / rehacer / repetir el último cambio

/texto   ?texto   n   N      buscar
:%s/viejo/nuevo/g            reemplazar en todo el archivo  (gc: preguntando)
:10,20s/^/#/                 comentar las líneas 10 a 20
:set number   :set nonumber  números de línea
:set paste                   pegar sin que se rompa la indentación
:e!                          descartar cambios y recargar
```

`vimtutor` (si `vim` está instalado) es un tutorial de 30 minutos que vale la pena hacer
una vez.

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| `vi` | Vim 9.1 completo (`vim.basic`) | Vim 8.2 **mínimo** (`vim-minimal`, sin `vimtutor`) |
| `vim` | Instalado | **No instalado** (`dnf install vim-enhanced`) |
| `nano` | Instalado | No instalado |
| `patch` | Instalado | No instalado (`dnf install patch`) |
| `xxd` | Instalado (viene con vim) | No (usá `od -c` o `hexdump -C`) |
| `vimdiff` | Instalado | No (usá `diff -y` o `sdiff`) |
| GNU `sed` / `grep` | 4.9 / 3.11 | 4.8 / 3.6 |

`vim-minimal` no tiene resaltado de sintaxis ni algunos plugins, pero los comandos de esta
guía funcionan todos.

## Encontrarlo sin internet

- `man diff` → `-u`, `-y`, `-r`, `-q`. `info diff` tiene la explicación del formato normal.
- `man sort` → `/-k, --key`: la sintaxis `-k2,2n`.
- `man sed` es corto; `info sed` tiene ejemplos (`/Examples`). En la línea de comandos,
  `sed --help` resume los comandos `s`, `d`, `p`, `i`, `a`.
- `man tr` → las clases `[:upper:]`, `[:space:]`…
- Dentro de `less`: `h`. Dentro de `vim`: `:help`, `:help :s`.
- `man ascii` → códigos de caracteres (para `tr` con `\r`, `\t`).

## Persistencia

Los filtros no cambian nada salvo que redirijas a un archivo o uses `sed -i` / `sort -o`.
Antes de modificar una configuración, `cp -a f f.orig`: después `diff -u f.orig f` te
muestra exactamente qué cambiaste.

## Errores típicos

- **`comando f > f`.** Vacía el archivo. Usá `-i`, `-o` o un temporal.
- **`uniq` sin `sort`.** Solo quita duplicados consecutivos.
- **`comm` con archivos sin ordenar.** Da resultados incorrectos (y avisa).
- **`sort` de números sin `-n`.** `10` queda antes de `9`.
- **`cut -d' '` sobre salida con varios espacios.** Usá `awk`.
- **`sudo echo x > /etc/f`.** La redirección no corre como root: `echo x | sudo tee /etc/f`.
- **Quedar atrapado en vi.** `Esc` y `:q!`.
- **Leer `diff` al revés.** `<` es el primer archivo, `>` el segundo; en `-u`, `-` es el
  primero y `+` el segundo.

## Autoevaluación

<details>
<summary>1. Guardá en <code>/opt/usuarios.txt</code> los nombres de usuario de <code>/etc/passwd</code> ordenados alfabéticamente.</summary>

`cut -d: -f1 /etc/passwd | sort > /opt/usuarios.txt`.
</details>

<details>
<summary>2. ¿Cuáles son las 5 IPs que más aparecen en un log donde la IP es el primer campo?</summary>

`awk '{print $1}' access.log | sort | uniq -c | sort -rn | head -5`.
</details>

<details>
<summary>3. Reemplazá <code>Port 22</code> por <code>Port 2222</code> en <code>sshd_config</code>, con copia de seguridad.</summary>

`sed -i.bak 's/^#\?Port 22$/Port 2222/' /etc/ssh/sshd_config`, y comprobá con
`diff /etc/ssh/sshd_config.bak /etc/ssh/sshd_config`.
</details>

<details>
<summary>4. Tenés dos listas de paquetes ordenadas. ¿Cómo sacás los que están en la primera y no en la segunda?</summary>

`comm -23 lista1 lista2`.
</details>

<details>
<summary>5. Guardá las líneas 50 a 60 de un archivo en otro.</summary>

`sed -n '50,60p' f > salida` (o `head -n 60 f | tail -n 11 > salida`).
</details>

<details>
<summary>6. En vi, ¿cómo reemplazás todas las apariciones de <code>http</code> por <code>https</code> y salís guardando?</summary>

`Esc`, `:%s/http/https/g`, `Enter`, `:wq`.
</details>
