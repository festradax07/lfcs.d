# Operaciones básicas de Git

**Dominio:** Essential Commands · Basic Git Operations · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/01-git.md` (leela antes, no durante)

El repo `/opt/lab/01/app` tiene la configuración de un servicio. Alguien subió un cambio que
lo rompe y hay que corregirlo **sin reescribir la historia**.

## Tareas

1. Encontrá el commit que dejó `workers=0` en `app.conf` y deshacelo de forma que quede
   registrado en la historia (los commits originales tienen que seguir estando).
2. Creá un tag **anotado** `v1.0.1` sobre el commit resultante.
3. Desde ese tag, creá la rama `hotfix/logging` con un commit que cambie `log_level` a `debug`.
   En `main`, `log_level` tiene que seguir en `info`.
4. Cloná el repo en `/srv/app`.
5. En `/root/respuestas/01-autor`, escribí el email del autor del commit que agregó el logging.

Verificá con `sudo lab check ec-01`.
