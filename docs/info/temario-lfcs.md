# Temario del LFCS

## ¿Cinco o seis dominios?

**Cinco.** La Linux Foundation reorganizó el examen en mayo de 2023. El temario anterior
tenía seis dominios y es el que todavía aparece en muchos cursos y repos viejos:

| Temario anterior (hasta 2023) | % |
|---|---|
| Essential Commands | 25 |
| Operation of Running Systems | 20 |
| User and Group Management | 10 |
| Networking | 12 |
| Service Configuration | 20 |
| Storage Management | 13 |

El temario vigente, que es el que usa este repo:

| Carpeta | Prefijo | Dominio | % |
|---|---|---|---|
| `scenarios/1-essential-commands` | `ec-` | Essential Commands | 20 |
| `scenarios/2-operations-deployment` | `od-` | Operations Deployment | 25 |
| `scenarios/3-networking` | `net-` | Networking | 25 |
| `scenarios/4-storage` | `st-` | Storage | 20 |
| `scenarios/5-users-groups` | `ug-` | Users and Groups | 10 |

Con el cambio, el examen dejó de depender de la distribución: no se elige Ubuntu o CentOS al
rendir. Por eso el laboratorio tiene un nodo de cada familia.

Fuente: [UPDATED Linux Foundation Certified System Administrator (LFCS) Exam](https://training.linuxfoundation.org/blog/updated-linux-foundation-certified-system-administrator-lfcs-exam/).
La lista oficial de competencias está en la página del examen en training.linuxfoundation.org
(sección *Domains & Competencies*). Conviene revisarla antes de rendir por si cambió.

## ¿Dónde va cada tema?

Los escenarios que ya existen (git, servicios, rendimiento, restricciones, disco, SSL)
**ya estaban bien clasificados** en Essential Commands: en el temario actual esas son,
literalmente, las seis competencias de ese dominio. Lo único que se cambió fue moverlos a
la carpeta `1-essential-commands/`.

`ec-00-apropos` (uso de `man`/`apropos`) no es una competencia oficial del temario nuevo:
en el viejo estaba en Essential Commands como *Read, and use system documentation*. Se
dejó en Essential Commands con el id `ec-00` porque es la habilidad que se usa en todo el
examen.

Temas que suelen generar duda sobre dónde ubicarlos:

| Tema | Dominio | Competencia |
|---|---|---|
| `cron`, `at`, timers de systemd | Operations Deployment | Manage or schedule jobs |
| `sysctl` | Operations Deployment | Configure kernel parameters |
| `apt`/`dnf`, repositorios | Operations Deployment | Search for, install, validate… packages |
| Arranque roto, `fsck`, modo rescate | Operations Deployment | Recover from hardware, OS, or filesystem failures |
| `virsh`, `virt-install` | Operations Deployment | Manage Virtual Machines |
| `podman`/`docker` | Operations Deployment | Configure container engines |
| SELinux (`semanage`, `restorecon`) | Operations Deployment | Create and enforce MAC |
| `chrony`, `timedatectl` | Networking | Set and synchronize system time |
| `nftables`/`firewalld`/`ufw`, NAT | Networking | Packet filtering, port redirection, NAT |
| nginx/HAProxy como proxy | Networking | Reverse proxies and load balancers |
| `/proc`, `/sys`, `tmpfs` | Storage | Manage and configure the virtual file system |
| NFS, NBD | Storage | Remote filesystems and network block devices |
| `autofs`, `systemd.automount` | Storage | Filesystem automounters |
| `iostat`, `iotop` (de disco) | Storage | Monitor storage performance |
| `/etc/profile`, `~/.bashrc` | Users and Groups | Environment profiles |
| `/etc/security/limits.conf`, `ulimit` | Users and Groups | User resource limits |
| `setfacl`/`getfacl` | Users and Groups | ACLs |
| `sssd`/`nslcd` contra LDAP | Users and Groups | LDAP user and group accounts |

Ojo con los solapamientos: los límites **de un servicio** (`LimitNOFILE=`, `ec-04`) son
Essential Commands; los límites **de un usuario** (`limits.conf`) son Users and Groups. El
rendimiento general (`ec-03`) es Essential Commands; el rendimiento **de disco** es Storage.

La tabla de cobertura con el estado de cada competencia está en el `README.md` de la raíz.
