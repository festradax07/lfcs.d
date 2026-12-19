# Restricciones de una aplicación: puertos y límites

**Dominio:** Essential Commands · Determine application and service specific constraints · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/04-restricciones.md` (leela antes, no durante)

`lab-api.service` tiene que responder `ok` en el puerto 8080, pero no levanta. Leé lo que
dice el servicio antes de tocar nada: hay más de un problema.

## Tareas

1. `lab-api.service` activo, y `curl -s localhost:8080` tiene que devolver `ok`.
2. El límite de archivos abiertos de `lab-api` tiene que ser 4096 o más, configurado de forma
   persistente para ese servicio (no para todo el sistema).
3. Lo que estaba ocupando el puerto 8080 no tiene que estar corriendo ni arrancar en el boot.
4. En `/root/respuestas/04-limite`, escribí el límite **soft** de archivos abiertos que tiene
   ahora el proceso de `lab-api` en ejecución, leído del propio proceso.

Verificá con `sudo lab check ec-04`.
