# Essential Commands — cheatsheet

Para repasar la semana del examen. El porqué de cada línea está en las guías.

## Documentación

```bash
apropos -s 8 <palabra>        man -f <nombre>         mandb           # si apropos no encuentra nada
man 5 <archivo>               man systemd.directives  help <interno>  # ulimit, cd, umask
```

Secciones: **1** comandos · **5** formatos de archivo · **7** conceptos · **8** administración.
En `man`: `/texto`, `n`, `N`, `/^ *-x` (opción), `/EXAMPLES`.

## Git

```bash
git config --global user.name/user.email       git log --oneline --graph --all
git log -S 'texto' / -G 'regex' / --author= / --grep= / --format='%h %an <%ae> %s'
git show <commit>[:archivo]    git blame archivo   git reflog
git revert --no-edit <commit>                  # deshacer SIN reescribir historia
git reset --soft|--mixed|--hard <commit>       # reescribe: solo local
git restore [--staged] archivo                 git stash / stash pop
git switch -c rama [desde]     git merge rama  git merge --abort
git tag -a v1 -m "msg" [commit]                git cat-file -t v1   # tag = anotado
git push origin v1 / --tags    git push -u origin main
git clone <url> <dir>          git remote -v / add / set-url
git init --bare /srv/git/x.git
```

## systemd

| Ruta | Quién | Prioridad |
|---|---|---|
| `/etc/systemd/system/` | vos | gana |
| `/run/systemd/system/` | runtime | — |
| `/usr/lib/systemd/system/` | paquetes | pierde (no editar) |

```bash
systemctl status|cat|show -p X app       systemctl list-units --failed
systemctl daemon-reload                  # después de tocar cualquier unidad
systemctl enable --now | disable --now | mask | unmask | reset-failed app
systemctl edit app                       # drop-in: app.service.d/override.conf
systemctl edit --full app   systemctl revert app
systemctl set-property app CPUQuota=50% MemoryMax=300M   # persistente
systemctl get-default / set-default multi-user.target
systemd-analyze verify <archivo>         systemd-cgtop
journalctl -u app -b -f --since "10 min ago" -p err -xe
useradd -r -s /usr/sbin/nologin <usuario>
```

```ini
[Unit]
Description=…
After=network-online.target
Wants=network-online.target

[Service]
Type=simple                 # oneshot (+RemainAfterExit=yes), forking, exec, notify
User=app
ExecStart=/ruta/absoluta
Restart=on-failure          # always, on-abnormal
Nice=15
LimitNOFILE=4096
Environment=K=v

[Install]
WantedBy=multi-user.target  # sin [Install] no hay enable
```

Drop-in para reemplazar `ExecStart=`: primero `ExecStart=` vacío.
Códigos: `203/EXEC` ruta/permiso/shebang · `217/USER` usuario · `200/CHDIR` directorio.
`mask` falla si la unidad está en `/etc/systemd/system`.

## Rendimiento

```bash
uptime   nproc   free -h (available)   vmstat 1 5   top (P M 1 k r c)
ps -eo pid,ppid,user,ni,stat,%cpu,%mem,unit,cmd --sort=-%cpu | head
pidstat 1 5    pidstat -d 1 5    iostat -xz 1 3    sar -u|-r|-d|-q [-f archivo]
systemctl status <PID>   ps -o unit= -p <PID>   cat /proc/<PID>/cgroup
renice -n 15 -p <PID>  (temporal)      Nice=15 en la unidad (persistente)
kill -TERM|-HUP|-9 <PID>   systemctl kill app   pkill -f patrón
journalctl -k | grep -i 'out of memory'
```

`top`: `wa` alto = disco · load alto con CPU ociosa = procesos en `D` (E/S).
Señales: 1 HUP · 2 INT · 9 KILL · 15 TERM.
sysstat en Ubuntu: `ENABLED="true"` en `/etc/default/sysstat`. Datos: `/var/log/sysstat` (Ubuntu), `/var/log/sa` (Alma).

## Restricciones

```bash
ss -tlnp ['sport = :8080']   lsof -i :8080   fuser -v 8080/tcp
cat /proc/<PID>/limits       prlimit -p <PID> [--nofile=4096:8192]
systemctl show app -p LimitNOFILE -p LimitNOFILESoft
systemctl list-dependencies [--reverse] app
namei -l /ruta     sudo -u app <cmd>     systemd-analyze security app
ausearch -m avc -ts recent   semanage port -a|-m -t http_port_t -p tcp <puerto>   # Alma
```

Servicios → `Limit*=` en la unidad. `limits.conf` es para sesiones (PAM), **no** para servicios.
Después de cambiar un límite: `restart` y comprobar en `/proc/<PID>/limits`.
Puerto < 1024 sin root: `AmbientCapabilities=CAP_NET_BIND_SERVICE`.

## Disco

```bash
df -hT   df -i   du -xh --max-depth=1 / | sort -h   du -sh * .[!.]*
find / -xdev -type f -size +100M -exec ls -lh {} +
lsof -nP +L1   lsof -nP -a +L1 /data          # borrados pero abiertos
: > /proc/<PID>/fd/<N>      truncate -s 0 archivo
mount --bind / /mnt/raiz && du -sh /mnt/raiz/<punto>   # tapado por un montaje
journalctl --disk-usage / --vacuum-size=200M  # persistente: SystemMaxUse= en journald.conf.d/
apt clean | dnf clean all     apt autoremove --purge | dnf remove --oldinstallonly
logrotate -d|-f /etc/logrotate.d/<x>          tune2fs -l|-m 1 <dev>
```

`df` ≠ `du` → borrado abierto, montaje encima, reserva de ext4 (5 %).
Espacio libre pero "No space left" → `df -i`.
Alma: journal en `/run` (RAM) hasta crear `/var/log/journal`.

## SSL/TLS

```bash
openssl x509 -in c.crt -noout -text | -subject -issuer | -dates | -enddate | -ext subjectAltName
openssl x509 -in c.crt -noout -checkend 2592000          # 1 = vence en ese plazo
openssl x509 -in c.crt -noout -pubkey | sha256sum ; openssl pkey -in k.pem -pubout | sha256sum
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out k.key ; chmod 600 k.key
openssl req -x509 -new -key k.key -out c.crt -days 365 -subj "/CN=x" -addext "subjectAltName=DNS:x,DNS:www.x"
openssl req -new -key k.key -out r.csr -subj "/CN=x" -addext "subjectAltName=DNS:x"
openssl x509 -req -in r.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out c.crt -days 365 -copy_extensions copy
openssl verify -CAfile ca.crt [-untrusted inter.crt] c.crt
openssl s_client -connect h:443 -servername h </dev/null 2>/dev/null | openssl x509 -noout -dates
openssl x509 -in c.crt -outform DER -out c.der     openssl pkcs12 -export -inkey k -in c -out x.p12
```

Confiar en una CA: Ubuntu `/usr/local/share/ca-certificates/*.crt` + `update-ca-certificates` ·
Alma `/etc/pki/ca-trust/source/anchors/` + `update-ca-trust`.

## Ubuntu vs Alma en este dominio

| | Ubuntu 24.04 | Alma 9 |
|---|---|---|
| SSH | `ssh.service` | `sshd.service` |
| Config. de servicios | `/etc/default/` | `/etc/sysconfig/` |
| Journal persistente | sí | no (crear `/var/log/journal`) |
| sysstat recolecta | no (activarlo) | sí |
| `/` | ext4 (reserva 5 %) | xfs |
| MAC | AppArmor | SELinux Enforcing |
| CAs | `update-ca-certificates` | `update-ca-trust` |
| `iotop`, `semanage` | instalar | instalar (`policycoreutils-python-utils`) |
