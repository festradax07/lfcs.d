# 06 · Certificados SSL/TLS

**Competencia:** Work with SSL certificates · **Escenario:** `ec-06-ssl`
· **man:** `openssl(1)`, `openssl-x509(1)`, `openssl-req(1)`, `openssl-genpkey(1)`, `openssl-pkey(1)`, `openssl-verify(1)`, `openssl-s_client(1)`, `x509v3_config(5)`

## Qué te pueden pedir

- Ver los datos de un certificado: sujeto, emisor, fechas, SAN, huella.
- Saber si un certificado vence pronto o ya venció.
- Encontrar qué clave privada corresponde a un certificado.
- Generar una clave privada y un certificado autofirmado con CN y SAN dados.
- Generar un CSR (pedido de firma) y firmarlo con una CA propia.
- Verificar una cadena de confianza; agregar una CA al almacén del sistema.
- Ver el certificado que presenta un servidor remoto.
- Convertir entre formatos (PEM, DER, PKCS#12).

## Cómo funciona

### Clave privada, clave pública, certificado

- La **clave privada** es secreta y se queda en el servidor (`chmod 600`).
- La **clave pública** se deriva de la privada.
- Un **certificado** es la clave pública más datos de identidad (a quién pertenece, quién lo
  firmó, hasta cuándo vale), **firmado** por una autoridad.

Un certificado y una clave "corresponden" si la clave pública del certificado es la que se
deriva de esa clave privada. Para comprobarlo, se comparan las dos claves públicas.

### Quién firma: CA, cadena, autofirmado

- Una **CA** (autoridad certificante) firma certificados con su propia clave privada.
- Un cliente confía en un certificado si puede armar una **cadena** desde él hasta una CA
  raíz que esté en su **almacén de confianza** (*trust store*).
- Entre el certificado del servidor y la raíz suele haber **intermedias**. El servidor tiene
  que enviarlas (archivo *fullchain*).
- Un certificado **autofirmado** se firma con su propia clave: emisor = sujeto. Nadie confía
  en él salvo que se agregue a mano.

### Campos que importan

| Campo | Qué es |
|---|---|
| `Subject` | A quién pertenece: `CN=` (nombre común), `O=`, `C=` |
| `Issuer` | Quién lo firmó. Igual al `Subject` → autofirmado |
| `Validity` | `notBefore` y `notAfter` (en UTC) |
| `Subject Alternative Name` (SAN) | Los nombres DNS/IP para los que vale. **Los navegadores y `curl` solo miran el SAN**, no el CN |
| `Basic Constraints` | `CA:TRUE` si puede firmar otros certificados |
| `Key Usage` / `Extended Key Usage` | Para qué sirve (firma, servidor TLS, cliente TLS) |
| `Serial Number` | Único por CA |

### Formatos

| Formato | Aspecto | Extensiones habituales |
|---|---|---|
| **PEM** | Texto Base64 entre `-----BEGIN …-----` y `-----END …-----` | `.pem`, `.crt`, `.key`, `.csr` |
| **DER** | Binario | `.der`, `.cer` |
| **PKCS#12** | Binario; certificado + clave (+ cadena), con contraseña | `.p12`, `.pfx` |

La extensión no garantiza nada: `head -1 archivo` dice si es PEM y de qué tipo.

## Comandos y archivos

### Ver un certificado

```bash
openssl x509 -in server.crt -noout -text           # todo
openssl x509 -in server.crt -noout -subject -issuer
openssl x509 -in server.crt -noout -dates          # notBefore y notAfter
openssl x509 -in server.crt -noout -enddate        # solo el vencimiento
openssl x509 -in server.crt -noout -ext subjectAltName
openssl x509 -in server.crt -noout -serial -fingerprint -sha256
openssl x509 -in server.crt -noout -checkend 2592000   # ¿vence en 30 días? (código 1 = sí)
```

`-noout` evita que imprima el certificado en Base64 al final.

### ¿Esta clave es de este certificado?

```bash
openssl x509 -in server.crt -noout -pubkey | sha256sum
openssl pkey -in key-a.pem -pubout | sha256sum
# Si los hashes coinciden, la clave corresponde.
```

Con claves RSA también se pueden comparar los módulos (`openssl x509 -noout -modulus` y
`openssl rsa -noout -modulus`). Comparar la clave pública sirve para cualquier algoritmo.

### Generar una clave

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out lab.key
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out lab-ec.key
openssl genpkey -algorithm ED25519 -out lab-ed.key
chmod 600 lab.key
openssl pkey -in lab.key -noout -text | head -1   # "Private-Key: (2048 bit, 2 primes)"
```

Para que el archivo nunca exista con permisos abiertos: `(umask 077; openssl genpkey …)`.

`genpkey` es la forma moderna; `genrsa` sigue existiendo.

### Certificado autofirmado

```bash
openssl req -x509 -new -key lab.key -out lab.crt -days 365 \
  -subj "/CN=lab.internal" \
  -addext "subjectAltName=DNS:lab.internal,DNS:www.lab.internal"
```

Clave y certificado en un solo paso: `-newkey rsa:2048 -keyout lab.key -noenc` en lugar de
`-key lab.key`. `-noenc` deja la clave sin contraseña (antes se llamaba `-nodes`, que
todavía funciona).

`-subj` con varios campos: `"/C=AR/O=Laboratorio/CN=lab.internal"`. Un SAN con IP:
`IP:192.168.56.11`.

### CSR y una CA propia

```bash
# 1. La CA: clave y certificado autofirmado
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out ca.key
openssl req -x509 -new -key ca.key -out ca.crt -days 3650 -subj "/CN=Lab CA"

# 2. El servidor: clave y CSR (pedido de firma)
openssl genpkey -algorithm RSA -out web.key
openssl req -new -key web.key -out web.csr -subj "/CN=web.lab.local" \
  -addext "subjectAltName=DNS:web.lab.local"
openssl req -in web.csr -noout -text                # revisar el pedido

# 3. La CA firma el CSR
openssl x509 -req -in web.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out web.crt -days 365 -copy_extensions copy

# 4. Verificar
openssl verify -CAfile ca.crt web.crt               # "web.crt: OK"
```

**`openssl x509 -req` no copia las extensiones del CSR** (incluido el SAN) salvo que se
pida con `-copy_extensions copy`. Otra forma es pasarlas con
`-extfile <(printf 'subjectAltName=DNS:web.lab.local')`.

Con una intermedia: `openssl verify -CAfile raiz.crt -untrusted intermedia.crt web.crt`.

### Confiar en una CA en todo el sistema

```bash
# Ubuntu
cp ca.crt /usr/local/share/ca-certificates/lab-ca.crt   # tiene que terminar en .crt
update-ca-certificates

# Alma
cp ca.crt /etc/pki/ca-trust/source/anchors/lab-ca.crt
update-ca-trust
```

Después `curl https://web.lab.local` confía sin `--cacert`. Para un solo comando:
`curl --cacert ca.crt https://…`.

### Ver el certificado de un servidor remoto

```bash
openssl s_client -connect server:443 -servername web.lab.local </dev/null
openssl s_client -connect server:443 -showcerts </dev/null        # toda la cadena
openssl s_client -connect server:443 </dev/null 2>/dev/null | openssl x509 -noout -dates
curl -vI https://web.lab.local 2>&1 | grep -iE 'subject|expire|issuer'
```

`-servername` envía el nombre (SNI): sin él, un servidor con varios sitios puede devolver
otro certificado. El `</dev/null` hace que `s_client` termine en lugar de esperar que
escribas.

### Convertir

```bash
openssl x509 -in web.crt -outform DER -out web.der          # PEM → DER
openssl x509 -in web.der -inform DER -out web.pem           # DER → PEM
openssl pkcs12 -export -inkey web.key -in web.crt -certfile ca.crt -out web.p12   # → PKCS#12
openssl pkcs12 -in web.p12 -nodes -out todo.pem              # PKCS#12 → PEM
cat web.crt intermedia.crt > fullchain.pem                   # cadena para un servidor web
```

### Dónde viven

| | Ubuntu | Alma |
|---|---|---|
| CAs del sistema (lectura) | `/etc/ssl/certs/` (`ca-certificates.crt`) | `/etc/pki/tls/certs/ca-bundle.crt` |
| Agregar una CA | `/usr/local/share/ca-certificates/*.crt` | `/etc/pki/ca-trust/source/anchors/` |
| Actualizar | `update-ca-certificates` | `update-ca-trust` |
| Convención para claves | `/etc/ssl/private/` (modo 700) | `/etc/pki/tls/private/` |

## Ubuntu vs Alma

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| OpenSSL | 3.0 | 3.5 |
| Sección del manual | `1ssl` (`man openssl-x509`) | `1ossl` (`man openssl-x509`) |
| Almacén de CAs | `ca-certificates` | `ca-trust` (p11-kit) |
| Formato de `-subject` | `subject=CN = web.lab.local` (con espacios) | `subject=CN=web.lab.local` |
| Política criptográfica | — | `update-crypto-policies`: puede rechazar claves o algoritmos débiles (por ejemplo, RSA < 2048 o SHA-1) |

Todos los comandos de esta guía se probaron en los dos nodos y funcionan igual. Lo único que
cambia es cómo se imprime el sujeto: si lo vas a comparar en un script, fijá el formato con
`-nameopt RFC2253` (`CN=web.lab.local` en las dos).

## Encontrarlo sin internet

- `man openssl` → lista de subcomandos; cada uno tiene su página `openssl-<subcomando>`.
- `man openssl-x509` → `/-checkend`, `/-ext`, `/-copy_extensions`.
- `man openssl-req` → `/EXAMPLES`: CSR, autofirmado, `-addext`.
- `man x509v3_config` → sintaxis de `subjectAltName`, `basicConstraints`, `keyUsage`.
- `man openssl-genpkey` → `/KEY GENERATION OPTIONS`: `rsa_keygen_bits`, `ec_paramgen_curve`.
- `man update-ca-certificates` (Ubuntu) / `man update-ca-trust` (Alma): rutas del almacén.
- `openssl x509 -help`: resumen rápido de opciones.

## Persistencia

Todo es archivos: lo que generás persiste. Lo que no:

- La confianza en una CA si copiaste el archivo pero no corriste `update-ca-certificates` /
  `update-ca-trust`.
- Un servicio que usa el certificado nuevo, si no lo recargaste (`systemctl reload`).

## Errores típicos

- **Olvidar `-noout`.** La salida termina con el certificado en Base64 y la fecha queda
  escondida arriba.
- **Certificado sin SAN.** El CN solo ya no alcanza para los clientes modernos. Siempre
  `-addext "subjectAltName=…"`.
- **Firmar un CSR y perder el SAN.** `openssl x509 -req` no copia extensiones: agregá
  `-copy_extensions copy`.
- **Clave privada legible por todos.** `chmod 600` y dueño `root` (o el usuario del
  servicio).
- **La fecha "a mano".** Si piden la fecha de vencimiento "tal como la muestra openssl",
  copiá el texto después de `notAfter=` sin cambiarle el formato.
- **Ubuntu: la CA nueva con extensión `.pem`.** `update-ca-certificates` solo toma archivos
  `.crt`.
- **Confundir cuál clave corresponde.** Compará claves públicas, no nombres de archivo ni
  fechas.

## Autoevaluación

<details>
<summary>1. ¿Cómo sabés si <code>web.crt</code> vence en los próximos 7 días?</summary>

`openssl x509 -in web.crt -noout -checkend 604800`: sale con código 1 (y dice "Certificate
will expire") si vence en ese plazo. O `-enddate` y mirás la fecha.
</details>

<details>
<summary>2. Hay tres claves en un directorio. ¿Cuál es la de <code>web.crt</code>?</summary>

Compará `openssl x509 -in web.crt -noout -pubkey` con `openssl pkey -in <clave> -pubout` de
cada una (por ejemplo, con `sha256sum` o `diff`).
</details>

<details>
<summary>3. ¿Cómo distinguís un certificado autofirmado?</summary>

`Subject` e `Issuer` son iguales: `openssl x509 -noout -subject -issuer`. También
`openssl verify -CAfile cert.crt cert.crt` da OK.
</details>

<details>
<summary>4. Firmaste un CSR con tu CA y <code>curl</code> se queja de que el nombre no coincide, aunque el CSR tenía SAN. ¿Qué pasó?</summary>

`openssl x509 -req` no copió las extensiones del CSR. Volvé a firmar con
`-copy_extensions copy` (o con `-extfile` y el SAN).
</details>

<details>
<summary>5. <code>curl https://web.lab.local</code> falla con "unable to get local issuer certificate". La CA es tuya. ¿Cómo lo arreglás para todo el sistema en Alma?</summary>

Copiá `ca.crt` a `/etc/pki/ca-trust/source/anchors/` y corré `update-ca-trust`. En Ubuntu:
`/usr/local/share/ca-certificates/` (con extensión `.crt`) y `update-ca-certificates`.
</details>

<details>
<summary>6. ¿Cómo ves la fecha de vencimiento del certificado de un servidor remoto?</summary>

`openssl s_client -connect host:443 -servername host </dev/null 2>/dev/null | openssl x509 -noout -enddate`.
</details>

## Práctica

`make start S=ec-06`
