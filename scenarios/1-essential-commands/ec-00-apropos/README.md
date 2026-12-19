# Encontrar el comando sin internet (man, apropos)

**Dominio:** transversal · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/00-documentacion.md` (leela antes, no durante)

En el examen no hay buscador: la referencia es lo que trae el sistema. Este escenario
te obliga a llegar a cada comando desde `apropos`, `man -k`, `whatis` y `man`.

Regla: nada de internet. `--help` vale.

## Tareas

1. `apropos` no encuentra nada (probá `apropos partition`). Hacé que vuelva a funcionar.
2. Convertí las tabulaciones de `/opt/lab/00/datos.tsv` en espacios y guardá el resultado
   en `/opt/lab/00/datos.txt`.
3. Guardá las líneas de `/opt/lab/00/numeros.txt` en orden inverso (la última primero)
   en `/opt/lab/00/invertido.txt`.
4. Partí `/opt/lab/00/grande.txt` en archivos de 100 líneas como máximo, con el prefijo
   `/opt/lab/00/parte_`.
5. En `/root/respuestas/00-seccion`, escribí el número de sección del manual que documenta
   el **formato del archivo** `/etc/fstab`.
6. En `/root/respuestas/00-comando`, escribí el nombre del comando que permite consultar y
   cambiar los límites de recursos de un **proceso que ya está corriendo**.

Verificá con `sudo lab check ec-00`.
