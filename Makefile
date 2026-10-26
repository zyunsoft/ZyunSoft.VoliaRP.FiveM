# Run the actual targets with external environment variables taking precedence.
# This keeps the usual `make <target>` interface while using -e for the included env files.
ifeq ($(ZYUNSOFT_ENV_BOOTSTRAPPED),)
.DEFAULT_GOAL := __zyunsoft_env_dispatch

.PHONY: __zyunsoft_env_dispatch
__zyunsoft_env_dispatch:
	@$(MAKE) --no-print-directory -e ZYUNSOFT_ENV_BOOTSTRAPPED=1 $(MAKECMDGOALS)

ifneq ($(strip $(MAKECMDGOALS)),)
$(MAKECMDGOALS): __zyunsoft_env_dispatch
endif

else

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
	@echo "  make build      - Зібрати локальний стек"
	@echo "  make up         - Запустити FiveM, Service та UI"
	@echo "  make down       - Зупинити локальний стек"
	@echo "  make restart    - Перезапустити локальний стек"
	@echo "  make logs       - Перегляд логів локального стека"
	@echo "  make ps         - Список контейнерів"
	@echo "  make pull       - Оновити базові образи"
	@echo "  make rebuild    - Повністю перебудувати образ"
	@echo "  make shell      - Відкрити shell контейнера"
	@echo "  make clean      - Видалити контейнери локального стека"
	@echo "  make ui-build       - Зібрати Client UI"
	@echo "  make ui-dev         - Запустити Vite та підключити UI з нього"
	@echo "  make ui-prod        - Зупинити Vite та повернути зібраний UI"
	@echo "  make ui-logs        - Перегляд логів Vite"
	@echo "  make screencapture-build - Зібрати ресурс screencapture"
	@echo "  make service-up      - Запустити ASP.NET Service з watch"
	@echo "  make service-down    - Зупинити ASP.NET Service"
	@echo "  make service-restart - Перезапустити ASP.NET Service"
	@echo "  make service-logs    - Перегляд логів ASP.NET Service"
	@echo "  make migrator-build - Зібрати образ мігратора PostgreSQL"
	@echo "  make migrate-up     - Застосувати всі міграції"
	@echo "  make migrate-down [VERSION=<версія>] - Відкотити останню або до вказаної міграції"
	@echo "  make character-reset NAME='<ім’я прізвище>' [APPLY=1] - Підготувати персонажа до повторного створення"
	@echo "  make character-reset CHARACTER_ID='<uuid>' [APPLY=1] - Вказати персонажа за ID, якщо імена збігаються"
	@echo "  make submodules-update - Оновити submodules та синхронізувати форки з upstream"

.PHONY: build
build:
	$(COMPOSE) build

.PHONY: up
up:
	bash tools/set-ui-mode.sh dev
	$(COMPOSE) up -d --remove-orphans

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
	bash tools/set-ui-mode.sh dev
	$(COMPOSE) up -d --force-recreate --remove-orphans

.PHONY: shell
shell:
	$(COMPOSE) exec fivem bash

.PHONY: clean
clean:
	$(COMPOSE) down --remove-orphans

.PHONY: ui-build
ui-build:
ifneq ($(IN_DEVCONTAINER),)
	corepack yarn install --immutable
	corepack yarn ui:client:typecheck
	corepack yarn ui:client:build
else
	$(COMPOSE) run --rm --build --no-deps ui \
		sh -lc 'yarn install --immutable && yarn ui:client:typecheck && yarn ui:client:build'
endif

.PHONY: ui-dev
ui-dev:
	bash tools/set-ui-mode.sh dev
	$(COMPOSE) up -d ui
	@echo "Перезапусти сервер FiveM, щоб застосувати ui_page dev-режиму."

.PHONY: ui-prod
ui-prod:
	bash tools/set-ui-mode.sh prod
	$(COMPOSE) stop ui
	@echo "Перезапусти сервер FiveM, щоб застосувати ui_page production-режиму."

.PHONY: ui-logs
ui-logs:
	$(COMPOSE) logs -f ui

.PHONY: screencapture-build
screencapture-build:
	bash tools/build-screencapture.sh

.PHONY: service-up
service-up:
	$(COMPOSE) up -d service

.PHONY: service-down
service-down:
	$(COMPOSE) stop service

.PHONY: service-restart
service-restart:
	$(COMPOSE) restart service

.PHONY: service-logs
service-logs:
	$(COMPOSE) logs -f service

.PHONY: migrator-build
migrator-build:
	$(COMPOSE) build migrator

.PHONY: migrate-up
migrate-up: migrator-build
	$(COMPOSE) run --rm migrator up

.PHONY: migrate-down
migrate-down: migrator-build
	$(COMPOSE) run --rm migrator down $(VERSION)

.PHONY: character-reset
character-reset:
	@if [[ -z "$(strip $(NAME))" && -z "$(strip $(CHARACTER_ID))" || -n "$(strip $(NAME))" && -n "$(strip $(CHARACTER_ID))" ]]; then echo "Вкажи рівно одне: NAME='<ім’я прізвище>' або CHARACTER_ID='<uuid>'. Без APPLY=1 команда лише покаже план."; exit 2; fi
	$(COMPOSE) exec -T service dotnet run --project tools/scripts/character-reset/CharacterReset.csproj -- $(if $(strip $(CHARACTER_ID)),--id "$(CHARACTER_ID)",--name "$(NAME)") $(if $(filter 1,$(APPLY)),--apply,)

.PHONY: submodules-update
submodules-update:
	bash tools/update-submodules.sh

endif
