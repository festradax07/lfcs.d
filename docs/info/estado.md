# Estado del repo

Revisión del 12 de octubre de 2026.

## Lo que hay

- Infraestructura completa: `Vagrantfile` con dos nodos, provisionamiento, runners de host y
  de nodo, biblioteca de checks, `Makefile`.
- **7 escenarios**, todos de Essential Commands (`ec-00` a `ec-06`). Cubren las seis
  competencias del dominio más uno transversal de documentación.
- Carpetas para los otros cuatro dominios, cada una con la lista de competencias y sin
  escenarios.
- Plantilla para documentar soluciones (`docs/solucion-template.md`); todavía no hay
  ningún `SOLUCION.md`.

Cobertura del temario: 6 de 34 competencias oficiales (todo Essential Commands, que pesa
20 % del examen).

## Cambios de esta revisión

- Escenarios movidos de `scenarios/<id>/` a `scenarios/<dominio>/<id>/`.
- `scripts/lab-vm`: `resolve` busca a profundidad 2; `list` agrupa por dominio.
- `scripts/lab`: `list` agrupa por dominio; la ayuda incluye `task`.
- Comentarios `# shellcheck source=` de los escenarios ajustados a `../../../lib/lab.sh`.
- `.gitignore` nuevo.
- README raíz: estructura nueva, `ec-00` dentro de Essential Commands, y se quitó la
  mención a una CI que no existe.
- Esta documentación (`docs/info/`).

## Limitaciones conocidas

- **Sin commits.** El repo está inicializado pero todo está sin trackear.
- **Sin CI.** `make lint` existe, pero no hay workflow que lo corra.
- **`make lint` no corre en este host**: faltan `shellcheck` y `ruby`
  (`sudo apt install shellcheck ruby`).
- **El `Vagrantfile` es de solo lectura** en el working tree. Si fue a propósito, está bien;
  si no, `chmod u+w Vagrantfile`.
- **libvirt**: las boxes `bento/*` se publican sobre todo para VirtualBox, VMware y
  Parallels. Con libvirt hay que pasar otras boxes por `LFCS_UBUNTU_BOX`/`LFCS_ALMA_BOX`.
  `vagrant snapshot` con libvirt depende de la versión del plugin `vagrant-libvirt`.
- **`ec-00` se puede "arreglar solo"**: `man-db` trae un timer diario (en Ubuntu) que
  regenera el índice. Si el nodo queda prendido mucho tiempo después de `make start`, la
  primera tarea puede aparecer resuelta.
- **`ec-03` pone la CPU al 100 %**: con 1 CPU, `vagrant ssh` y la terminal van lentas hasta
  frenar `cache-warmer`.
- **`ec-05` no es persistente**: el montaje loop de `/data` no está en `/etc/fstab`. Tras un
  reboot del nodo hay que volver a correr `make start S=ec-05`.
- **Código duplicado**: el listado de escenarios está implementado igual en `scripts/lab` y
  en `scripts/lab-vm`. Si cambia el formato, hay que tocar los dos.
- Los escenarios no se probaron en las VMs como parte de esta revisión. Se verificaron el
  listado y la resolución de nombres con la estructura nueva, y la sintaxis de los runners
  (`bash -n`).

## Próximos pasos sugeridos

1. Primer commit.
2. Instalar `shellcheck` y `ruby` y pasar `make lint`.
3. `make up` y correr cada escenario en los dos nodos para confirmar que la reorganización
   no rompió nada.
4. Escenarios de los dominios con más peso: Operations Deployment y Networking (25 % cada
   uno). Candidatos sencillos para arrancar: `od-01-sysctl`, `od-02-cron`, `net-01-ssh`,
   `net-02-firewall`.
5. Un workflow de CI que corra `make lint`.
