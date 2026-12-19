# Certificados SSL/TLS

**Dominio:** Essential Commands · Work with SSL certificates · **Nodo:** cualquiera

**Teoría:** `teoria/1-essential-commands/06-ssl.md` (leela antes, no durante)

En `/opt/lab/06` hay un certificado y dos claves privadas. Solo una de las claves corresponde
al certificado.

## Tareas

1. En `/root/respuestas/06-expira`, escribí la fecha de vencimiento de
   `/opt/lab/06/server.crt` tal como la muestra `openssl` (lo que va después de `notAfter=`).
2. En `/root/respuestas/06-clave`, escribí el nombre del archivo (`key-a.pem` o `key-b.pem`)
   de la clave que corresponde al certificado.
3. Generá una clave RSA de 2048 bits en `/etc/lab/tls/lab.key`, legible solo por root.
4. Generá un certificado autofirmado `/etc/lab/tls/lab.crt` para esa clave, con:
   - `CN=lab.internal`
   - Subject Alternative Names `lab.internal` y `www.lab.internal`
   - validez de 365 días

Verificá con `sudo lab check ec-06`.
