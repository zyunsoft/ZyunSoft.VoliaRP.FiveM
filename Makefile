include .env
-include .env.local

.EXPORT_ALL_VARIABLES:

SHELL := bash
COMPOSE := docker compose
RESOURCE_DIR := txData/server/resources/volia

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
	@echo "  make build-resources - Зібрати Lua-ресурс FiveM"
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

.PHONY: build-resources
build-resources:
	@set -Eeuo pipefail; \
	for side in client server shared; do \
		if [ -d "$(RESOURCE_DIR)/$$side" ]; then rm -r -- "$(RESOURCE_DIR)/$$side"; fi; \
		mkdir -p "$(RESOURCE_DIR)/$$side"; \
	done; \
	while IFS= read -r -d '' source; do \
		relative="$${source#src/Shared/}"; \
		install -Dm644 "$$source" "$(RESOURCE_DIR)/shared/$$relative"; \
	done < <(find src/Shared -type f -name '*.lua' -print0); \
	while IFS= read -r -d '' source; do \
		relative="$${source#src/Client/}"; \
		install -Dm644 "$$source" "$(RESOURCE_DIR)/client/$$relative"; \
	done < <(find src/Client -type f -name '*.lua' -print0); \
	while IFS= read -r -d '' source; do \
		relative="$${source#src/Server/}"; \
		install -Dm644 "$$source" "$(RESOURCE_DIR)/server/$$relative"; \
	done < <(find src/Server -type f -name '*.lua' -print0)
	yarn ui:client:build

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
