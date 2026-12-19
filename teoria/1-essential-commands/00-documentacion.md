# 00 · Documentación del sistema

**Competencia:** transversal (en el temario anterior era *Read, and use system documentation*)
· **Escenario:** `ec-00-apropos` · **man:** `man(1)`, `apropos(1)`, `mandb(8)`, `man-pages(7)`

En el examen no hay buscador. Lo único que tenés es lo que trae el sistema. Si sabés
llegar en 30 segundos a la página correcta y a la línea correcta, no necesitás memorizar
opciones.

## Qué te pueden pedir

No hay tareas sobre `man` en sí: se usa en todas las demás. Indirectamente:

- Encontrar el comando que hace algo cuando no sabés cómo se llama.
- Encontrar la opción exacta de un comando que conocés.
- Encontrar el formato de un archivo de configuración (`fstab`, `crontab`, `sshd_config`).
- Encontrar una directiva de systemd (`Restart=`, `LimitNOFILE=`, `Nice=`).

## Cómo funciona

### Las secciones del manual

Una misma palabra puede tener páginas en varias secciones. `crontab(1)` es el comando;
`crontab(5)` es el formato del archivo.

| Sección | Contenido | Ejemplo |
|---|---|---|
| 1 | Comandos de usuario | `ls(1)`, `git(1)` |
| 2 | Llamadas al sistema (kernel) | `open(2)` |
| 3 | Funciones de bibliotecas | `printf(3)` |
| 4 | Archivos especiales (`/dev`) | `null(4)` |
| **5** | **Formatos de archivo y configuración** | `fstab(5)`, `crontab(5)`, `sshd_config(5)` |
| 6 | Juegos | |
| **7** | **Conceptos, convenciones, panoramas** | `signal(7)`, `systemd.directives(7)`, `hier(7)` |
| **8** | **Comandos de administración (root)** | `mount(8)`, `useradd(8)`, `mandb(8)` |

Las secciones 1, 5, 7 y 8 son las del examen. Algunos paquetes usan subsecciones: las
páginas de OpenSSL están en `1ssl` en Ubuntu y en `1ossl` en Alma.

`man crontab` abre la primera sección que encuentra (la 1). Para el formato:
`man 5 crontab`.

### El índice: por qué apropos puede no encontrar nada

`apropos` y `whatis` no leen las páginas: buscan en un **índice** (una base de datos en
`/var/cache/man/`). Si el índice no existe o está viejo, `apropos` dice
`nothing appropriate` aunque las páginas estén instaladas.

`mandb` regenera el índice. En Ubuntu lo hace solo un timer diario (`man-db.timer`); en Alma
se regenera al instalar paquetes con `dnf`. Si acabás de instalar algo y `apropos` no lo
encuentra, corré `mandb`.

## Comandos y archivos

### Buscar sin saber el nombre

```bash
apropos partition            # busca en nombre y descripción corta (= man -k)
apropos -s 8 partition       # solo en la sección 8
apropos -a disk partition    # -a: que aparezcan TODAS las palabras
apropos '^ip'                # es una expresión regular: páginas que empiezan con "ip"
apropos -e passwd            # -e: coincidencia exacta del nombre
whatis passwd                # descripción corta de cada página llamada passwd (= man -f)
man -K 'LimitNOFILE'         # busca el texto en TODAS las páginas (lento, pero encuentra)
```

Estrategia cuando no sabés el nombre: pensá en el **sustantivo** de lo que querés hacer
(`limit`, `resource`, `certificate`, `partition`) y probá `apropos` con eso. Si devuelve
demasiado, sumá `-s 8` o `-a` con otra palabra.

### Moverse dentro de una página

`man` usa `less` para mostrar la página:

| Tecla | Acción |
|---|---|
| `/texto` | Buscar hacia adelante |
| `n` / `N` | Siguiente / anterior coincidencia |
| `/^ *-n` | Buscar la opción `-n` al principio de línea (más útil que `/-n`) |
| `/EXAMPLES` | Saltar a la sección de ejemplos (no todas las páginas la tienen) |
| `g` / `G` | Principio / final |
| `q` | Salir |

Las secciones de una página casi siempre son NAME, SYNOPSIS, DESCRIPTION, OPTIONS,
EXAMPLES, FILES, SEE ALSO. **FILES** te dice qué archivos usa el comando y **SEE ALSO**, a
qué otras páginas ir.

### systemd: un índice de todas las directivas

`systemd.directives(7)` es un índice: para cada directiva (`Restart=`, `Nice=`,
`LimitNOFILE=`, `WantedBy=`) dice en qué página está documentada.

```bash
man systemd.directives       # después /LimitNOFILE
```

Las páginas que más se usan:

| Página | Qué documenta |
|---|---|
| `systemd.unit(5)` | `[Unit]` e `[Install]`: dependencias, orden, `WantedBy=` |
| `systemd.service(5)` | `[Service]`: `Type=`, `ExecStart=`, `Restart=` |
| `systemd.exec(5)` | Entorno de ejecución: `User=`, `Nice=`, `Limit*=`, `Environment=` |
| `systemd.resource-control(5)` | cgroups: `CPUQuota=`, `MemoryMax=` |
| `systemd.timer(5)` | Timers |
| `systemd.special(7)` | Targets especiales: `multi-user.target`, `default.target` |

### Otras fuentes del sistema

```bash
comando --help               # resumen de opciones; casi siempre más rápido que man
help cd                      # ayuda de los comandos internos de bash (cd, ulimit, read)
type ulimit                  # ¿es interno, alias, función o binario?
info coreutils               # algunos proyectos GNU documentan más en info que en man
ls /usr/share/doc/<paquete>  # ejemplos y documentación extra del paquete
dpkg -L <paquete> | grep man # Ubuntu: qué páginas instaló un paquete
rpm -qd <paquete>            # Alma: documentación de un paquete
```

`ulimit` es un comando interno de bash. `man ulimit` engaña: en Ubuntu abre `ulimit(3)`, una
función de C; en Alma, una página genérica de los internos de bash. `help ulimit` va directo.

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| Páginas base | `manpages`, `manpages-dev` | `man-pages` |
| Regenerar índice | `mandb` (y `man-db.timer` diario) | `mandb` (y `dnf` al instalar) |
| OpenSSL | `man openssl-x509` (sección `1ssl`) | `man openssl-x509` (sección `1ossl`) |
| Imágenes mínimas | Pueden venir sin páginas: `unminimize` | Traen las páginas |

## Encontrarlo sin internet

| Si necesitás… | Probá |
|---|---|
| El formato de un archivo de `/etc` | `man 5 <archivo>`; si no existe, `apropos -s 5 <palabra>` |
| Una directiva de systemd | `man systemd.directives` y buscá la directiva |
| Un comando de administración | `apropos -s 8 <sustantivo>` |
| Un concepto (señales, jerarquía de directorios) | `man 7 signal`, `man hier` |
| Una opción de un comando que conocés | `<cmd> --help \| grep <palabra>` |

## Persistencia

Nada que persistir: la documentación es de solo lectura. Lo único que cambia es el índice,
que `mandb` guarda en `/var/cache/man/`.

## Errores típicos

- **Abrir la sección equivocada.** `man crontab` muestra el comando, no el formato del
  archivo. Si la página no habla de lo que buscás, probá `man -f <nombre>` para ver qué
  secciones existen.
- **Rendirse con `apropos` vacío.** Puede ser el índice: `mandb` y probá de nuevo.
- **Leer la página entera.** Buscá con `/`. Si está, la encontrás en segundos.
- **Olvidarse de los internos de bash.** `cd`, `ulimit`, `umask`, `read` y `export` se
  documentan con `help`.

## Autoevaluación

<details>
<summary>1. ¿En qué sección está el formato de <code>/etc/fstab</code> y por qué?</summary>

En la 5, la de formatos de archivo. `man 5 fstab`.
</details>

<details>
<summary>2. <code>apropos partition</code> devuelve "nothing appropriate" pero <code>man fdisk</code> funciona. ¿Qué pasa?</summary>

Las páginas están, pero falta el índice o está desactualizado. `mandb` lo regenera.
</details>

<details>
<summary>3. Necesitás saber en qué sección de una unidad va <code>LimitNOFILE=</code>. ¿Cómo lo buscás?</summary>

`man systemd.directives` → `/LimitNOFILE` → dice `systemd.exec(5)`. Las opciones de
`systemd.exec(5)` van en `[Service]`.
</details>

<details>
<summary>4. ¿Cómo encontrás el comando que cambia los límites de un proceso que ya está corriendo?</summary>

`apropos limit` (o `apropos -a process limit`): aparece `prlimit(1)`, "get and set process
resource limits".
</details>

<details>
<summary>5. <code>man ulimit</code> muestra una función de C. ¿Dónde está la documentación del comando?</summary>

`ulimit` es un comando interno de bash: `help ulimit`. `type ulimit` lo confirma ("is a
shell builtin").
</details>

## Práctica

`make start S=ec-00`
