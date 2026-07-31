include .env
-include .env.local

.EXPORT_ALL_VARIABLES:

COMPOSE := docker compose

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
	@echo "  make build-resources - Зібрати C#-ресурс FiveM"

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
	$(COMPOSE) down
	$(COMPOSE) build --no-cache
	$(COMPOSE) up -d

.PHONY: shell
shell:
	$(COMPOSE) exec fivem bash

.PHONY: clean
clean:
	$(COMPOSE) down --remove-orphans

.PHONY: build-resources
build-resources:
	@if command -v dotnet >/dev/null 2>&1; then \
		dotnet build --configuration Release ZyunSoft.VoliaRP.FiveM.slnx; \
	else \
		docker build --target build-base -t voliarp-fivem-build-base .; \
		docker run --rm -v "$(CURDIR):/workspace" -w /workspace voliarp-fivem-build-base dotnet build --configuration Release ZyunSoft.VoliaRP.FiveM.slnx; \
	fi
