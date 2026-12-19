# Disco lleno

**Dominio:** Essential Commands · Troubleshoot diskspace issues · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/05-disco.md` (leela antes, no durante)

`/data` está casi lleno y producción se queja. Hay que liberar espacio sin romper nada.

## Tareas

1. `/data` tiene que quedar por debajo del 50 % de uso.
2. No se puede borrar nada de `/data/logs/actual/`: son los logs vigentes.
3. `log-shipper.service` tiene que seguir activo.
4. No puede quedar ningún archivo borrado pero todavía abierto ocupando espacio en `/data`.
5. En `/root/respuestas/05-oculto`, escribí la ruta absoluta del **directorio oculto** que
   más espacio ocupaba.

Ojo: `du` y `df` no van a coincidir. Entender por qué es la mitad del ejercicio.

Verificá con `sudo lab check ec-05`.
