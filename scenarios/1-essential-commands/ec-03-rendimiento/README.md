# Diagnosticar consumo de CPU y disco

**Dominio:** Essential Commands · Monitor and troubleshoot system performance and services · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/03-rendimiento.md` (leela antes, no durante)

El nodo está lento. Hay al menos un proceso que se come la CPU y otro que escribe en disco
sin parar. Ninguno tiene un nombre que lo delate en `ps`.

## Tareas

1. En `/root/respuestas/03-cpu`, escribí el nombre de la **unidad systemd** responsable del
   consumo de CPU (por ejemplo `algo.service`).
2. Esa unidad tiene que quedar detenida y **no volver a arrancar**, ni sola ni en el boot.
3. En `/root/respuestas/03-io`, escribí el nombre de la unidad systemd responsable de las
   escrituras en disco.
4. Esa unidad tiene que seguir corriendo, pero con prioridad de CPU *nice* 15 o más,
   configurada de forma persistente.

Herramientas útiles: las que trae `procps` y `sysstat`. Pensá cómo pasar de un PID a su unidad.

Verificá con `sudo lab check ec-03`.
