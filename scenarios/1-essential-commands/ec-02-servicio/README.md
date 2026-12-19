# Crear y reparar un servicio systemd

**Dominio:** Essential Commands · Create, configure, and troubleshoot services · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/02-servicios.md` (leela antes, no durante)

`heartbeat.service` debería escribir una línea en `/var/log/heartbeat.log` cada 5 segundos,
pero no arranca.

## Tareas

1. Hacé que `heartbeat.service` quede **activo**.
2. Que arranque solo en cada boot.
3. Que se reinicie automáticamente si el proceso muere con error.
4. Que corra como el usuario de sistema `heartbeat`, sin shell de login. El log tiene que
   seguir creciendo.

No modifiques lo que hace el script: solo cómo se instala y se ejecuta.

Verificá con `sudo lab check ec-02`.
