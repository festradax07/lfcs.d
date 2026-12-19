NODE ?= ubuntu
SHELL_SCRIPTS := $(shell find lib provision scenarios scripts tests -type f \( -name '*.sh' -o -path 'scripts/*' \))

# Si shellcheck o ruby no están instalados, se usan por Docker.
SHELLCHECK := $(if $(shell command -v shellcheck),shellcheck,docker run --rm -v "$(CURDIR):/mnt" -w /mnt koalaman/shellcheck:stable)
RUBY       := $(if $(shell command -v ruby),ruby,docker run --rm -v "$(CURDIR):/mnt" -w /mnt ruby:3-alpine ruby)

.PHONY: up down reset list start check task test lint

up:            ## Levanta los nodos y guarda el snapshot base
	scripts/lab up

down:          ## Apaga los nodos
	vagrant halt

reset:         ## Vuelve al snapshot base: make reset (todos) o make reset ONLY=alma
	scripts/lab reset $(ONLY)

list:
	@scripts/lab list

start:         ## make start S=ec-02 [NODE=alma]
	scripts/lab start $(S) $(NODE)

check:         ## make check S=ec-02 [NODE=alma]
	scripts/lab check $(S) $(NODE)

task:
	scripts/lab task $(S) $(NODE)

test:          ## Prueba escenarios con su solución: make test [S=ec-02] [NODE=alma]
	scripts/lab test $(or $(S),all) $(NODE)

lint:
	$(SHELLCHECK) -x $(SHELL_SCRIPTS)
	$(RUBY) -c Vagrantfile
