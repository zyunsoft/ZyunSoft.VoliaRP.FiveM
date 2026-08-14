include .env
-include .env.local

.EXPORT_ALL_VARIABLES:

SHELL := bash
COMPOSE := docker compose

ifneq ($(IN_DEVCONTAINER),)
ifeq ($(strip $(HOST_WORKSPACE_FOLDER)),)
$(error HOST_WORKSPACE_FOLDER має бути заданий у devcontainer)
endif
endif

.PHONY: help
help:
	@echo "Доступні команди:"
	@echo "  make build      - Зібрати образ"
	@echo "  make up         - Запустити контейнер"
	@echo "  make down       - Зупинити контейнер"
	@echo "  make restart    - Перезапустити контейнер"
	@echo "  make logs       - Перегляд логів"
	@echo "  make ps         - Список контейнерів"
	@echo "  make pull       - Оновити базові образи"
	@echo "  make rebuild    - Повністю перебудувати образ"
	@echo "  make shell      - Відкрити shell контейнера"
	@echo "  make clean      - Видалити зупинені контейнери"
	@echo "  make build-ui       - Зібрати frontend UI"
	@echo "  make ui-client-dev  - Увімкнути Vite UI development режим"
	@echo "  make ui-client-prod - Увімкнути локальний production UI"
	@echo "  make service-dev-up   - Запустити ASP.NET Service у режимі watch"
	@echo "  make service-dev-down - Зупинити ASP.NET Service у режимі watch"
	@echo "  make service-dev-logs - Перегляд логів ASP.NET Service"
	@echo "  make migrator-build - Зібрати образ мігратора PostgreSQL"
	@echo "  make migrate-up     - Застосувати всі міграції"
	@echo "  make migrate-down [VERSION=<версія>] - Відкотити останню або до вказаної міграції"
	@echo "  make submodules-update - Підтягнути останні версії git submodule"

.PHONY: build
build:
	$(COMPOSE) build

.PHONY: up
up:
	$(COMPOSE) up -d

.PHONY: down
down:
	$(COMPOSE) down

.PHONY: restart
restart:
	$(COMPOSE) restart

.PHONY: logs
logs:
	$(COMPOSE) logs -f

.PHONY: ps
ps:
	$(COMPOSE) ps

.PHONY: pull
pull:
	$(COMPOSE) pull

.PHONY: rebuild
rebuild:
	$(COMPOSE) build --no-cache
	$(COMPOSE) up -d --force-recreate

.PHONY: shell
shell:
	$(COMPOSE) exec fivem bash

.PHONY: clean
clean:
	$(COMPOSE) down --remove-orphans

.PHONY: build-ui
build-ui:
ifneq ($(IN_DEVCONTAINER),)
	corepack yarn install --immutable
	corepack yarn ui:client:typecheck
	corepack yarn ui:client:build
else
	$(COMPOSE) --profile ui-dev run --rm --build --no-deps ui-dev \
		sh -lc 'yarn install --immutable && yarn ui:client:typecheck && yarn ui:client:build'
endif

.PHONY: ui-client-dev
ui-client-dev:
	bash scripts/set-ui-mode.sh dev
	$(COMPOSE) --profile ui-dev up -d ui-dev
	@echo "Перезапусти сервер FiveM, щоб застосувати ui_page dev-режиму."

.PHONY: ui-client-prod
ui-client-prod:
	bash scripts/set-ui-mode.sh prod
	$(COMPOSE) --profile ui-dev stop ui-dev
	@echo "Перезапусти сервер FiveM, щоб застосувати ui_page production-режиму."

.PHONY: service-dev-up
service-dev-up:
	$(COMPOSE) --profile service-dev up -d service-dev

.PHONY: service-dev-down
service-dev-down:
	$(COMPOSE) --profile service-dev stop service-dev

.PHONY: service-dev-logs
service-dev-logs:
	$(COMPOSE) --profile service-dev logs -f service-dev

.PHONY: migrator-build
migrator-build:
	$(COMPOSE) build migrator

.PHONY: migrate-up
migrate-up: migrator-build
	$(COMPOSE) run --rm migrator up

.PHONY: migrate-down
migrate-down: migrator-build
	$(COMPOSE) run --rm migrator down $(VERSION)

.PHONY: submodules-update
submodules-update:
	git submodule sync --recursive
	git submodule update --init --recursive --remote
