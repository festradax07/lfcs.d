# Teoría

La parte práctica del laboratorio está en `scenarios/`. Acá está lo que hay que entender para
resolverlos sin memorizar recetas: cómo funciona cada cosa, dónde se configura, qué cambia
entre Ubuntu y Alma y cómo encontrarlo en el examen, donde no hay internet.

## Cómo usarla

1. Leé la guía de la competencia antes de abrir el escenario.
2. Hacé el escenario (`make start S=<id>`) sin volver a la guía. Si te trabás, buscá en
   `man`, no acá: es lo que vas a tener en el examen.
3. Cuando el check pase, contestá las preguntas de autoevaluación del final de la guía.
4. Escribí tu `SOLUCION.md` (ver `docs/solucion-template.md`).
5. La semana del examen, repasá solo con el `cheatsheet.md` de cada dominio.

## Estructura de cada guía

| Sección | Para qué |
|---|---|
| **Qué te pueden pedir** | Las tareas típicas del examen para esa competencia |
| **Cómo funciona** | El modelo mental: qué pasa por dentro |
| **Comandos y archivos** | Lo que se usa, con ejemplos que se pueden copiar |
| **Ubuntu vs Alma** | Lo que cambia entre familias (comprobado en los nodos del lab) |
| **Encontrarlo sin internet** | Qué página de `man` o qué búsqueda lleva a la respuesta |
| **Persistencia** | Qué se pierde con un reboot y cómo evitarlo |
| **Errores típicos** | Lo que hace perder puntos |
| **Autoevaluación** | Preguntas con la respuesta escondida |

## Dominios

| Dominio | Peso | Guías | Cheatsheet |
|---|---|---|---|
| [Essential Commands](1-essential-commands/README.md) | 20 % | 12 | [cheatsheet](1-essential-commands/cheatsheet.md) |
| Operations Deployment | 25 % | — | — |
| Networking | 25 % | — | — |
| Storage | 20 % | — | — |
| Users and Groups | 10 % | — | — |

Los datos específicos de cada distribución (rutas, paquetes, versiones) se comprobaron en
los nodos del laboratorio: Ubuntu 24.04.5 (systemd 255, OpenSSL 3.0, git 2.43) y
AlmaLinux 9.8 (systemd 252, OpenSSL 3.5, git 2.52), en diciembre de 2026.
