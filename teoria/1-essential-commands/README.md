# Essential Commands — teoría

**Peso en el examen:** 20 % · **Escenarios:** `ec-00` a `ec-06`

| # | Guía | Competencia oficial | Escenario |
|---|---|---|---|
| 00 | [Documentación del sistema](00-documentacion.md) | (transversal: se usa en todo el examen) | `ec-00-apropos` |
| 01 | [Git](01-git.md) | Basic Git Operations | `ec-01-git` |
| 02 | [Servicios systemd](02-servicios.md) | Create, configure, and troubleshoot services | `ec-02-servicio` |
| 03 | [Rendimiento](03-rendimiento.md) | Monitor and troubleshoot system performance and services | `ec-03-rendimiento` |
| 04 | [Restricciones de servicios](04-restricciones.md) | Determine application and service specific constraints | `ec-04-restricciones` |
| 05 | [Espacio en disco](05-disco.md) | Troubleshoot diskspace issues | `ec-05-disco` |
| 06 | [Certificados SSL/TLS](06-ssl.md) | Work with SSL certificates | `ec-06-ssl` |

Repaso rápido de todo el dominio: [cheatsheet.md](cheatsheet.md).

## Orden sugerido

**00 primero, siempre.** Saber encontrar las cosas en `man` es lo que te salva cuando te
olvidás una opción, y en el examen te va a pasar.

Después, **02 → 03 → 04**: las tres hablan de systemd y cada una se apoya en la anterior.
Rendimiento y restricciones son, en gran parte, "leer y cambiar propiedades de una unidad".

**01, 05 y 06** son independientes y se pueden hacer en cualquier orden.

## Lo que une al dominio

Casi todo Essential Commands se reduce a tres preguntas:

1. **¿Qué está pasando?** `systemctl status`, `journalctl`, `ps`, `top`, `ss`, `df`/`du`,
   `openssl x509 -noout -text`.
2. **¿Dónde se configura?** Unidades y drop-ins de systemd, archivos de `/etc`, la propia
   configuración del programa.
3. **¿Sobrevive a un reboot?** Lo que se hace con un comando suele ser temporal; lo que va
   a un archivo suele ser persistente. El examen casi siempre pide lo segundo.
