# 11 · grep y expresiones regulares (básicas y extendidas)

**Competencia:** Search file content using grep · Analyze text using basic and extended regular expressions
· **Escenario:** — · **man:** `grep(1)`, `regex(7)`, `sed(1)`

## Qué te pueden pedir

- Encontrar las líneas que contienen (o no) un texto, en un archivo o en un árbol.
- Contar coincidencias, listar solo los archivos que coinciden.
- Filtrar un archivo de configuración sin comentarios ni líneas vacías.
- Extraer direcciones IP, correos, fechas o códigos de error de un log.
- Escribir una expresión regular que cumpla un patrón dado ("líneas que empiezan con un
  número de 3 dígitos y terminan en `.conf`").

## Cómo funciona

### Una regex describe un patrón de texto

`grep` lee línea por línea e imprime las que **contienen** algo que encaja con el patrón.
No hace falta que toda la línea encaje: para eso están las anclas `^` y `$`.

### BRE vs ERE

Hay dos dialectos POSIX. Tienen los mismos metacaracteres; la diferencia es **cuáles
necesitan `\`**:

| Significado | BRE (`grep`, `sed`) | ERE (`grep -E`, `sed -E`, `awk`) |
|---|---|---|
| 1 o más | `\+` | `+` |
| 0 o 1 | `\?` | `?` |
| Alternativa | `a\|b` | `a|b` |
| Grupo | `\( \)` | `( )` |
| Repeticiones | `\{n,m\}` | `{n,m}` |
| Un `+` literal | `+` | `\+` |

`\+`, `\?` y `\|` en BRE son extensiones de GNU (funcionan en Linux, no en todo Unix).
**Regla práctica: usá siempre `grep -E`** y escapá lo que quieras literal.

`egrep` y `fgrep` existen pero están obsoletos: usá `grep -E` y `grep -F`.

### Metacaracteres comunes a las dos

| Patrón | Encaja con |
|---|---|
| `.` | Cualquier carácter (uno) |
| `*` | El anterior, **0 o más** veces |
| `^` · `$` | Principio · fin de línea |
| `[abc]` | Uno de esos caracteres |
| `[^abc]` | Cualquiera **menos** esos |
| `[a-z]`, `[0-9]` | Rango |
| `[[:digit:]]`, `[[:alpha:]]`, `[[:space:]]`, `[[:upper:]]`, `[[:alnum:]]`, `[[:punct:]]` | Clases POSIX (van **dentro** de `[ ]`) |
| `\.` | Un punto literal |
| `\b` · `\<` `\>` | Borde de palabra · inicio / fin de palabra (GNU) |
| `\w` · `\s` | Carácter de palabra · espacio (GNU) |
| `\1`, `\2` | Lo que capturó el grupo 1, 2 (*backreference*) |

### Cuantificadores (ERE)

| Patrón | Veces |
|---|---|
| `a*` | 0 o más |
| `a+` | 1 o más |
| `a?` | 0 o 1 |
| `a{3}` | Exactamente 3 |
| `a{2,}` | 2 o más |
| `a{2,4}` | Entre 2 y 4 |
| `(ab)+` | El grupo, 1 o más veces |

Los cuantificadores son **codiciosos**: toman lo máximo posible. `grep -o 'a.*b'` sobre
`a1b a2b` devuelve la línea entera, no `a1b`.

### Regex no es glob

| | Glob (shell, `find -name`) | Regex (`grep`, `sed`, `find -regex`) |
|---|---|---|
| Cualquier cosa | `*` | `.*` |
| Un carácter | `?` | `.` |
| `*.log` | Termina en `.log` | "cero o más `.`... seguido de `log`" — no es lo mismo |

Por eso **el patrón de grep va entre comillas simples**: si no, la shell expande `*` y
`?` antes de que grep lo vea.

## Comandos y archivos

### grep: opciones que se usan

```bash
grep 'error' f                # líneas que contienen "error"
grep -i 'error' f             # sin distinguir mayúsculas
grep -v '^#' f                # las que NO coinciden
grep -w 'root' f              # palabra completa (no "chroot")
grep -x 'texto' f             # la línea entera
grep -n 'x' f                 # con número de línea
grep -c 'x' f                 # cuántas LÍNEAS coinciden
grep -o 'x' f                 # solo la parte que coincide, una por línea
grep -l 'x' *.conf            # solo nombres de archivo que coinciden   (-L: los que no)
grep -h / -H                  # sin / con nombre de archivo delante
grep -r 'x' /etc              # recursivo (no sigue symlinks; -R sí)
grep -r --include='*.conf' 'x' /etc    # solo esos archivos   (--exclude, --exclude-dir)
grep -A 3 / -B 3 / -C 3 'x' f # 3 líneas después / antes / alrededor
grep -E 'a|b' f               # ERE
grep -F '1.2.3.4' f           # literal: sin regex (el . no es comodín)
grep -e '-x' f                # patrón que empieza con "-"
grep -f patrones.txt f        # un patrón por línea del archivo
grep -q 'x' f && echo sí      # silencioso: solo el código de salida (para scripts)
grep -m 1 'x' f               # parar en la primera
grep -P '\d+(?=ms)' f         # Perl (lookahead, \d): GNU, no siempre disponible
```

Código de salida: **0 si encontró**, 1 si no, 2 si hubo un error.

### Recetas

```bash
grep -Ev '^\s*(#|$)' /etc/ssh/sshd_config        # sin comentarios ni líneas vacías
grep -E '^[^:]+:[^:]*:0:' /etc/passwd             # usuarios con UID 0
grep -E '(/bin/bash|/bin/sh)$' /etc/passwd        # con shell bash o sh
grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' access.log | sort | uniq -c | sort -rn   # IPs
grep -oE '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[a-z]{2,}' f    # correos
grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}' f           # líneas que empiezan con una fecha
grep -E 'HTTP/[0-9.]+" 5[0-9]{2}' access.log      # respuestas 5xx
grep -E '\b(error|fail(ed|ure)?)\b' -i f          # error, fail, failed, failure
grep -E '^(.)(.).?\2\1$' palabras                 # palíndromos de 4-5 letras (backreferences)
grep -c '' f                                      # contar líneas (como wc -l)
```

### Las mismas regex en otros comandos

```bash
sed -E 's/[0-9]{3}-[0-9]{4}/XXX-XXXX/g' f         # ocultar teléfonos
sed -E 's/^(\w+)=(.*)$/\2=\1/' f                  # intercambiar con grupos
find /var/log -regextype posix-extended -regex '.*/[a-z]+\.[0-9]+\.gz'   # regex sobre la RUTA COMPLETA
awk '/^[0-9]+$/' f                                # awk usa ERE
less → /error|warn                                # less también usa ERE
journalctl -u ssh -g 'Failed|Invalid'             # journalctl -g (--grep) acepta regex
```

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| GNU grep | 3.11 | 3.6 |
| `egrep` / `fgrep` | Funcionan (obsoletos: usá `-E` / `-F`) | Funcionan |
| `grep -P` | Disponible | Disponible |
| Alias `grep='grep --color=auto'` | Sí | Sí |
| `zgrep` (en `.gz`) | Sí | Sí (y `xzgrep`) |

Con `LANG` en UTF-8, los rangos tipo `[a-z]` pueden incluir letras acentuadas según el
locale; `[[:lower:]]` es más predecible. `LC_ALL=C grep ...` fuerza bytes ASCII (y es más
rápido).

## Encontrarlo sin internet

- `man 7 regex` → la diferencia entre BRE y ERE, clases `[:name:]`, backreferences.
- `man grep` → `/REGULAR EXPRESSIONS`: sección completa con los cuantificadores y la
  frase "In basic regular expressions the meta-characters ?, +, {, |, (, and ) lose their
  special meaning".
- `grep --help` → resumen de todas las opciones en una pantalla.
- `info grep` → `Usage` tiene preguntas frecuentes con ejemplos.
- `info sed` → `/BRE syntax` y `/ERE syntax`.

## Persistencia

`grep` solo lee. Si piden guardar resultados, redirigí (`> archivo`) y revisá el formato
pedido: con `-r` o varios archivos, `grep` antepone `archivo:` a cada línea (`-h` lo quita).

## Errores típicos

- **Patrón sin comillas.** La shell expande `*`, `?`, `[ ]`, `|`.
- **`+`, `?`, `|`, `{}` en `grep` sin `-E`.** Se toman como literales.
- **Olvidar escapar el punto.** `192.168.1.1` también encaja con `192x168y1z1`. Usá
  `192\.168\.1\.1` o `grep -F`.
- **Confundir `-c` con cantidad de coincidencias.** Cuenta **líneas**. Para ocurrencias:
  `grep -o x f | wc -l`.
- **Usar glob en grep.** `grep '*.conf'` no significa "termina en `.conf`": eso es
  `grep '\.conf$'`.
- **Clases POSIX sin el corchete exterior.** `[:digit:]` es "uno de `:`, `d`, `i`, `g`,
  `t`"; lo correcto es `[[:digit:]]`.
- **`^` dentro y fuera de corchetes.** `^a` = empieza con `a`; `[^a]` = cualquier cosa menos
  `a`.

## Autoevaluación

<details>
<summary>1. Mostrá <code>/etc/ssh/sshd_config</code> sin comentarios ni líneas vacías.</summary>

`grep -Ev '^\s*(#|$)' /etc/ssh/sshd_config` (o `grep -v '^#' f | grep -v '^$'`).
</details>

<details>
<summary>2. ¿Qué diferencia hay entre <code>grep 'ab+'</code> y <code>grep -E 'ab+'</code>?</summary>

Sin `-E` (BRE), `+` es literal: busca `ab+`. Con `-E`, busca `a` seguido de una o más `b`.
En BRE de GNU, lo segundo se escribe `ab\+`.
</details>

<details>
<summary>3. Listá los archivos de <code>/etc</code> que contienen la palabra <code>Listen</code>, sin mostrar errores.</summary>

`grep -rlw 'Listen' /etc 2>/dev/null`.
</details>

<details>
<summary>4. Escribí una regex para líneas que sean exactamente un número de 3 a 5 dígitos.</summary>

`grep -E '^[0-9]{3,5}$'`.
</details>

<details>
<summary>5. ¿Cuántas veces aparece "error" (no cuántas líneas) en un log?</summary>

`grep -oi 'error' log | wc -l`.
</details>

<details>
<summary>6. Encontrá en <code>/etc/passwd</code> los usuarios cuyo nombre empieza con vocal y usan <code>/bin/bash</code>.</summary>

`grep -E '^[aeiou][^:]*:.*:/bin/bash$' /etc/passwd`.
</details>

<details>
<summary>7. Mostrá cada línea que contiene "timeout" con las 2 líneas anteriores y las 2 siguientes, con número de línea.</summary>

`grep -n -C 2 'timeout' f`.
</details>
