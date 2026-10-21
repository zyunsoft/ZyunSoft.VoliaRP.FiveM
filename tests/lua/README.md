# Перевірки життєвого циклу Volia

Запуск із кореня репозиторію з Lua 5.3/5.4:

```sh
lua tests/lua/volia.spec.lua
```

Альтернатива без встановленого Lua:

```sh
npx --yes --package fengari-node-cli fengari tests/lua/volia.spec.lua
```

Окремі перевірки синхронізації та спавну можна запустити так:

```sh
npx --yes --package fengari-node-cli fengari tests/lua/air-alert-sync.spec.lua
npx --yes --package fengari-node-cli fengari tests/lua/air-alert-client.spec.lua
npx --yes --package fengari-node-cli fengari tests/lua/spawn-surface.spec.lua
```

Перевірки виконують справжні Lua-файли ресурсу з підміненою мережею,
таймерами, станами й native-функціями. Охоплюють синхронізацію повітряних
тривог і налаштувань користувача, повторні запити погоди, HTTP-таймаути,
перенесення tempID, повторну ініціалізацію, готовність оточення та скасування
спавну, а також пошук поверхні й очищення streaming focus.
Живий сервер не запускається й не перезапускається.

Ігрова перевірка все одно потрібна: OneSync, реплікація state bags,
завантаження моделей та реальні callback `spawnmanager` тут моделюються.
