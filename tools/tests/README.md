# Player presentation regression tests

Run from the repository root using Lua 5.3+:

```sh
lua tools/tests/appearance-styles.lua
lua tools/tests/character-appearance.lua
lua tools/tests/loadscreen.lua
```

If Lua is unavailable, replace `lua` with `npx --yes --package fengari-node-cli fengari`.

The tests load the actual resource modules with mocked FiveM natives. They cover
manifest initialization, native and collection hairstyles, overlay isolation,
complete owner snapshots, stale revisions, failure recovery, equipped clothing,
spawn readiness and loadscreen/NUI acknowledgement ordering.

They do not verify rendering or GTA asset availability inside a running game.

## Character creation controls

Run with Node.js 22.13 or newer:

```sh
node tools/tests/character-creation.cjs
```

This loads the actual TypeScript controller with mocked NUI transport and camera scheduling.
It checks mutually exclusive modals, linked inheritance, numeric steps, overlay opacity,
and cancellation of pending edits when a character snapshot arrives or the screen closes.
It does not verify browser layout or GTA rendering.

## Character creation persistence

```sh
lua tools/tests/character-creation-persistence.lua
dotnet run --project tools/tests/character-creation-service/CharacterCreationServiceChecks.csproj
```

The Lua checks cover coalesced HTTP writes, ordered gender changes, disconnect identity,
retry, explicit name submission and completion. The service checks exercise domain
operations and appearance mapping with an in-memory repository; they do not access PostgreSQL.

Стартовий одяг редактора визначено в `txData/server/resources/volia/shared/player/starter-outfits.json`:
UI показує заготовки, FiveM реєструє їхні компоненти, сервіс перевіряє статеву відповідність,
а міграція `202610180100` реєструє шаблони предметів. При завершенні створення сервіс видає
п'ять реальних предметів в активний порожній аутфіт в одній транзакції зі збереженням персонажа.
Перемикання заготовок не створює предметів; повторне завершення для Ready не видає їх знову.

Перевірка прев’ю одягу під час завантаження моделі:

```sh
npx --yes --package fengari-node-cli fengari tools/tests/character-outfit-preview.lua
```

Дані вже випущених міграцій стартового одягу зафіксовані в `Migrations/Data/StarterClothing*.json`.
Зміна робочого каталогу не повинна змінювати результат виконання старої міграції.
