# Player presentation regression tests

Run from the repository root using Node.js 22+ and the installed Yarn dependencies. The runner prepares the shared contract fixture and treats Lua stderr as a failed check:

```sh
node tools/tests/run-lua.mjs tools/tests/appearance-styles.lua
node tools/tests/run-lua.mjs tools/tests/character-appearance.lua
node tools/tests/run-lua.mjs tools/tests/loadscreen.lua
```

Run the complete Lua suite, including module syntax checks, with `yarn test:lua`.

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
node tools/tests/run-lua.mjs tools/tests/preview-presentation.lua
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
node tools/tests/run-lua.mjs tools/tests/photo-studio.lua
node tools/tests/run-lua.mjs tools/tests/photo-studio-client.lua
node tools/tests/photo-studio.cjs
```

Перевіряються серверні ACE-права й власник сеансу, приватний вимір, шлях і метадані кадру,
перевірка WebP та межі розміру, мінімальний інтервал зйомки, відновлення після відхиленого кадру,
повернення до того самого персонажа у спільний вимір і обмежений перелік сценаріїв.
Збереження ігрової позиції перед фотосесією перевіряє `character-position-persistence.lua`.

## Character creation persistence

```sh
node tools/tests/run-lua.mjs tools/tests/character-creation-persistence.lua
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
node tools/tests/run-lua.mjs tools/tests/character-outfit-preview.lua
```

Дані стартового одягу зберігаються в `Migrations/Data/StarterClothing*.json` і застосовуються
під час створення таблиць одягу.

Пакетне збереження позицій:

```sh
node tools/tests/run-lua.mjs tools/tests/character-position-persistence.lua
dotnet run --project tools/tests/character-creation-service/CharacterCreationServiceChecks.csproj -- --position-database-check
```

Для перевірки PostgreSQL потрібна змінна `ConnectionStrings__Postgres`. Тест створює лише
тимчасову таблицю `characters` із `ON COMMIT DROP` і не змінює персонажів у робочій таблиці.
Перевіряє пакетний SQL, фільтр Ready та захист координат від перезапису збереженням зовнішності.

FiveM бере серверні координати лише після успішного «Почати грати», у routing bucket `0`.
Останній зразок оновлюється раз на секунду; пакет надсилається раз на 60 секунд. Вихід ставить
останню позицію в ту саму послідовну чергу. Невдалі записи повторюються наступного інтервалу,
а нові позиції замінюють старі. Endpoint: `PUT /api/fivem/server/characters/positions`.

Кожен замір координат містить `observedAtUnixMilliseconds`. Час зростає для кожного персонажа;
повторний вхід у межах ресурсу зберігає цей порядок. Основна міграція персонажів `202609050200` створює
`position_observed_at`: SQL приймає лише новіший замір, тому запізнілі HTTP-запити
та повтори не повертають персонажа на стару позицію. Явна серверна зміна позиції також
оновлює цю позначку. Відповідь API містить `updatedCharacterIds` і `updated`;
FiveM змінює локальний кеш лише для підтверджених ідентифікаторів. Черга ділиться на пакети до 4096 записів.
При зупинці ресурсу останні позиції потрапляють у локальний KVP-журнал тієї самої черги.
Після рестарту черга повторно надсилається сервісу, а вибір персонажа отримує останню
позицію з журналу навіть тоді, коли HTTP-збереження ще не завершилося.

Вертикальна стабілізація спавну:

```sh
node tools/tests/run-lua.mjs tools/tests/spawn-surface.lua
node tools/tests/run-lua.mjs tools/tests/spawn-position-validation.lua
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

## Узгоджені NUI операції

`shared/ui/contracts.json` визначає callbacks, повідомлення, серверні/локальні операції,
групи взаємного виключення, правила очікування та повідомлення про успіх.
`NuiBridge` створює ідентифікатор команди. Клієнтський `UI.callback` зберігає її стан,
а `UI.requestServer` та серверний `UI.Requests` доставляють команду й результат через
одну пару подій. Обробник функції є власником завершення: `done` викликається після
фактичного результату. Швидкі callbacks залишаються звичайними запитами.

Завершення HTTP/NUI очікування не скасовує мутацію. Через 90 секунд інтерфейс показує
попередження про незавершену дію; повтор приєднується до тієї самої команди.
Втрачені відповіді відновлюються повторним запитом. Запізнілі результати надходять через
`ui:operation-result`; централізовані toast усувають дублювання між подією та відповіддю.
Невідомі прострочені команди відхиляються, але вже прийняті незавершені операції
не видаляються через таймаут. Завершені результати зберігаються щонайменше 120 секунд.
Є обмеження розміру, кількості команд, частоти й груп одночасних операцій.

Створення передає `operationId` до сервісу. Міграція `202610220100` додає
`character_creation_commands`: квитанція та персонаж записуються в одній транзакції
під блокуванням рядка персонажа. Повтор команди не видає одяг знову й не перезаписує
новіші дані. Інший payload із тим самим ID відхиляється. Невизначений HTTP результат
повторюється з тим самим ID, черга збереження до підтвердження не звільняється.
Транспортна пам'ять є сесійною; довготривала квитанція потрібна саме для створення.
Невизначена операція може залишатися в очікуванні під час тривалої недоступності сервісу.
Час браузера, FiveM та сервісу повинен бути синхронізованим (перевіряється вікно 120 секунд).

Чат використовує цей самий транспорт. Сервер визначає автора, перевіряє UTF-8,
тип, довжину, готовність персонажа, частоту та доставляє повідомлення гравцям
у межах 20 метрів у тому самому routing bucket. UI відображає тільки серверні
повідомлення; демонстраційний режим доступний лише поза FiveM.

Нові перевірки: `tests/lua/ui-requests.spec.lua`, `tests/lua/chat.spec.lua`,
`tests/ui/operations.test.ts`, `tests/ui/request-fingerprint.test.ts`, браузерні
перевірки серверного echo та єдиного toast для запізнілого результату.
Lua перевіряє виробничий маршрут NUI–клієнт–сервер із підміною FiveM natives;
HTTP сервіс перевіряється окремо. PostgreSQL перевірка використовує тимчасові таблиці
та ізольовану схему для двох конкурентних транзакцій, не змінюючи робочих персонажів.
Це не замінює перевірку підключеним FiveM клієнтом: мережеву доставку, OneSync,
завантаження Node export та фактичний spawn потрібно додатково перевіряти в грі.
