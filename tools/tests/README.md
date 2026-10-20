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

## Reusable presentation preview

```sh
npx --yes --package fengari-node-cli fengari tools/tests/preview-presentation.lua
```

Екран задає профіль точок фокуса, параметрів камери та за потреби пози чи блокування педа.
`Volia.Presentation.start(owner, profile)` починає сеанс, `update(owner)` оновлює кадр,
`focus/orbit/zoom/reset` керують камерою, а `stop(owner)` відновлює стан педа й ігрову камеру.
Для фотосесії профіль може передати `getTarget`, щоб показувати вибрану сутність; якщо її ще
немає, камера чекатиме замість автоматичного показу педа гравця.

Тест перевіряє спільний фокус/обертання/масштаб, власника екрана, позу й розморожування педа,
воду та повернення ігрової камери. Він не перевіряє композицію кадру в запущеній грі.
`configureCamera(owner, values)` приймає перевірені відстань, кути в градусах, FOV і висоту фокуса;
`cameraState(owner)` повертає поточні параметри для інтерфейсу й запису кадру.

## Адмінська фотостудія

```sh
npx --yes --package fengari-node-cli fengari tools/tests/photo-studio.lua
npx --yes --package fengari-node-cli fengari tools/tests/photo-studio-client.lua
node tools/tests/photo-studio.cjs
```

Перевіряються серверні ACE-права й власник сеансу, приватний вимір, шлях і метадані кадру,
перевірка WebP та межі розміру, мінімальний інтервал зйомки, відновлення після відхиленого кадру,
повернення до того самого персонажа у спільний вимір і обмежений перелік сценаріїв.
Збереження ігрової позиції перед фотосесією перевіряє `character-position-persistence.lua`.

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
міграція `202610190100` створює таблиці одягу й одразу реєструє шаблони предметів.
При завершенні створення сервіс видає
п'ять реальних предметів в активний порожній аутфіт в одній транзакції зі збереженням персонажа.
Перемикання заготовок не створює предметів; повторне завершення для Ready не видає їх знову.

Перевірка прев’ю одягу під час завантаження моделі:

```sh
npx --yes --package fengari-node-cli fengari tools/tests/character-outfit-preview.lua
```

Дані стартового одягу зберігаються в `Migrations/Data/StarterClothing*.json` і застосовуються
під час створення таблиць одягу.

Пакетне збереження позицій:

```sh
npx --yes --package fengari-node-cli fengari tools/tests/character-position-persistence.lua
dotnet run --project tools/tests/character-creation-service/CharacterCreationServiceChecks.csproj -- --position-database-check
```

Для перевірки PostgreSQL потрібна змінна `ConnectionStrings__Postgres`. Тест створює лише
тимчасову таблицю `characters` із `ON COMMIT DROP` і не змінює персонажів у робочій таблиці.
Перевіряє пакетний SQL, фільтр Ready та захист координат від перезапису збереженням зовнішності.

FiveM бере серверні координати лише після успішного «Почати грати», у routing bucket `0`.
Останній зразок оновлюється раз на секунду; пакет надсилається раз на 30 секунд. Вихід ставить
останню позицію в ту саму послідовну чергу. Невдалі записи повторюються наступного інтервалу,
а нові позиції замінюють старі. Endpoint: `PUT /api/fivem/server/characters/positions`.

Кожен замір координат містить `observedAtUnixMilliseconds`. Час зростає для кожного персонажа;
повторний вхід у межах ресурсу зберігає цей порядок. Основна міграція персонажів `202609050200` створює
`position_observed_at`: SQL приймає лише новіший замір, тому запізнілі HTTP-запити
та повтори не повертають персонажа на стару позицію. Явна серверна зміна позиції також
оновлює цю позначку. Відповідь API містить `updatedCharacterIds` і `updated`;
FiveM змінює локальний кеш лише для підтверджених ідентифікаторів. Черга ділиться на пакети до 4096 записів.

Вертикальна стабілізація спавну:

```sh
npx --yes --package fengari-node-cli fengari tools/tests/spawn-surface.lua
npx --yes --package fengari-node-cli fengari tools/tests/spawn-position-validation.lua
```

`client/features/player/spawn-surface.lua` шукає першу поверхню строго під збереженими X/Y,
зупиняється на воді перед морським дном та піднімає вже зануреного персонажа до води.
Сухі підводні інтер'єри залишаються на своїй підлозі. Сервер підтверджує реальну позицію ped
за X/Y з допуском 3 метри; зміна Z під час вертикальної стабілізації дозволена.

Виправлений спавн завантажує колізії нижче початкової точки, навіть коли земля ще не відома.
Результат підтверджується серверною позицією ped після OneSync-синхронізації (до 3 секунд),
після чого висота фіксується для кнопки «Почати грати». Початковий підйом дозволено лише
до рівня відомої водної ділянки з `shared/world/water-surfaces.lua`, з допуском на хвилі.
Числові межі стандартних водних прямокутників взято з
https://github.com/tofudeadeye/tofu-dynamic-water/blob/main/water.xml .
Кастомні водойми, змінені рівні та водойми, яких немає в цьому наборі, потрібно додавати до таблиці окремо.
