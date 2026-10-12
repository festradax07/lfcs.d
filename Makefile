NODE ?= ubuntu
SHELL_SCRIPTS := $(shell find lib provision scenarios scripts -type f \( -name '*.sh' -o -path 'scripts/*' \))

.PHONY: up down reset list start check task lint

up:            ## Levanta los nodos y guarda el snapshot base
	scripts/lab up

down:          ## Apaga los nodos
	vagrant halt

reset:         ## Vuelve al snapshot base: make reset (ambos) o make reset ONLY=alma
	scripts/lab reset $(ONLY)

list:
	@scripts/lab list

start:         ## make start S=ec-02 [NODE=alma]
	scripts/lab start $(S) $(NODE)

check:         ## make check S=ec-02 [NODE=alma]
	scripts/lab check $(S) $(NODE)

task:
	scripts/lab task $(S) $(NODE)

lint:
	shellcheck -x $(SHELL_SCRIPTS)
	ruby -c Vagrantfile
