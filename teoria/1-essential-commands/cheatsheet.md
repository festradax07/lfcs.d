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

## Archivos y enlaces

```bash
mkdir -p a/{b,c}   cp -a src/ dst/ (conserva todo)   cp -a src/. dst/ (contenido)
mv -t dir/ a b     rm -r dir   rmdir dir   rm -- -raro   \cp (saltar alias -i en Alma)
ln orig hard       ln -s /ruta/abs enlace   ln -sr  ln -sfn   readlink -f enlace
ls -li   stat f    find / -xdev -samefile f | -inum N   find . -xtype l (rotos)
```

Hard link: mismo inodo, no cruza filesystems, no a directorios. Symlink: ruta, puede romperse.
`ln` = como `cp`: **primero lo que existe**.

## Permisos

```bash
chmod 640 f   chmod u+x,g-w,o= f   chmod -R u=rwX,go=rX dir   chmod g-s dir (00755)
chown ana:dev f   chown ana: f   chown -R app: dir   (chown primero, chmod de bits después)
umask 027 (→ 640/750)   namei -l /ruta   stat -c '%a %U:%G %n' f
chmod 4755 (SUID) 2775 (SGID dir: hereda grupo) 1777 (sticky: solo el dueño borra) 3770
find / -xdev -type f -perm -4000 | -perm /6000 | -perm -o+w   find / -nouser
```

Dir: `r` listar · `w` crear/borrar (con `x`) · `x` entrar. `S`/`T` mayúscula = falta la `x`.
Umask usuario: Ubuntu `0002`, Alma `0022`. `getfacl` en Ubuntu: `apt install acl`.

## Buscar

```bash
find /var -type f -name '*.log' -size +5M -mtime -7 -user x -printf '%s %p\n' > out 2>/dev/null
find . \( -name '*.a' -o -name '*.b' \) -exec chmod 640 {} +      find ... -print0 | xargs -0 rm
find / -maxdepth 2 -newermt '2026-12-01' -empty -delete (al final; probar sin -delete)
type x   which -a x   dpkg -S /ruta | rpm -qf /ruta   locate (instalar + updatedb)
```

`-size -1M` = vacíos (usar `-1024k`). `-mtime +7` = 8 días o más. Comodines entre comillas.

## Contenido, pagers y vi

```bash
diff -u a b   diff -rq d1 d2   cmp a b   comm -23 a b (ordenados)   patch f < x.patch
head -n 20 | tail -n +5 | tail -F   sed -n '10,20p' f   wc -l   cat -A   tac
cut -d: -f1,7   awk -F: '$3>=1000{print $1}'   paste -sd,   column -t
sort -t: -k3,3n   sort -u   sort -o f f   sort | uniq -c | sort -rn | head
tr a-z A-Z   tr -d '\r'   tr -s ' '   sed -i.bak 's|a|b|g' f   sed '/^#/d;/^$/d'
echo x | sudo tee [-a] /etc/f        # nunca: cmd f > f
```

`less`: `/` `n` `N` `g` `G` `F` `&patrón` `-N` `q`.
`vi`: `i a o` · `Esc` · `:wq` `:q!` · `dd yy p u .` · `gg G :42` · `/x n` · `:%s/a/b/g` · `:set nu`.
Alma: solo `vi` (vim-minimal); sin `vim`, `nano`, `patch`.

## grep y regex

```bash
grep -i -v -w -x -n -c -o -l -r -A2 -B2 -C2 -E -F -q   grep -r --include='*.conf' x /etc
grep -Ev '^\s*(#|$)' f                    # sin comentarios ni vacías
grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' f  # IPs
grep -o x f | wc -l                       # ocurrencias (no líneas)
```

`.` uno · `*` 0+ · `+` 1+ · `?` 0/1 · `{n,m}` · `^ $` · `[^x]` · `[[:digit:]]` · `\b` · `( | )` · `\1`.
BRE (`grep`, `sed`): `\+ \? \| \( \) \{ \}`. ERE (`-E`): sin barras. Patrón **entre comillas simples**.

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
| Alias `cp/mv/rm -i` de root | no | sí |
| umask de usuario | `0002` | `0022` |
| Editor | `vim`, `nano` | solo `vi` (vim-minimal) |
| `locate` | `plocate` (instalar) | `mlocate` (instalar) |
