# Перевірки життєвого циклу Volia

Після `yarn install --immutable` запустіть із кореня репозиторію:

```sh
yarn test:lua
```

Вибрані сценарії:

```sh
node tools/tests/run-lua.mjs tests/lua/volia.spec.lua tests/lua/air-alert-sync.spec.lua
```

Runner готує fixture з реального shared JSON-контракту, перевіряє синтаксис усіх Lua-модулів і запускає сценарії у Fengari. Lua-помилки в stderr завершують перевірку невдало навіть тоді, коли CLI повертає код 0.

Перевіряються актуальні connection/session, NUI callback та screen lifecycle, user settings, state bag підписки, повторні запити синхронізації й безпечний пошук поверхні. Застарілі phase/environment/spawn модулі більше не завантажуються тестами.

OneSync, реальна реплікація, завантаження GTA-моделей і фізика перевіряються окремо у грі. Повна карта модулів та команд перевірки — у `docs/hud-architecture.md`.
