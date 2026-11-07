# Ядро ресурсів

[Карта архітектури](README.md) · [Фічі](features.md) · [Всі модулі](modules.md)

Шляхи нижче відносні до `txData/server/resources/volia`, якщо не вказано інше.

## Час і КД

`shared/core/clock.lua`: `Volia.Clock.elapsed(started, now?)` — різниця ігрового
таймера з урахуванням переповнення. Не змішувати її з Unix-часом збереження.

`shared/core/cooldowns.lua`: незалежний екземпляр у клієнті й сервері.

| API | Значення |
| --- | --- |
| `Cooldowns.try(key, ms, subject?)` | Починає КД, якщо попередній минув; відмова не продовжує його |
| `Cooldowns.remaining(key, subject?)` | Перевіряє без запуску КД |
| `Cooldowns.take(key, capacity, rate, subject?)` | Token bucket для серії дій, зокрема чату й редагування зовнішності |
| `clear`, `clearRate`, `clearSubject`, `prune` | Явне очищення; серверний адаптер очищає гравця на disconnect |
| client `tryAction`, `checkAction`, `notifyBlocked` | Інтерактивна перевірка зі спільним тостом |

`subject` на сервері — source гравця. Ключі мають namespace домену.
`clear()` не використовувати для обходу користувацького КД; допустимий виняток —
довірений серверний перезапуск preview, який фіксує новий початок його вікна.
Таймаут HTTP, час очікування анімації, інтервал знімків стану та debounce логів —
не обов’язково КД користувацької дії. Детальніше: [cooldowns.md](../cooldowns.md).

## UI: transport, екрани, введення

`client/core/ui/transport.lua`, `server/core/ui/requests.lua` володіють ID операцій,
повторами, дедуплікацією та доставкою фактичного результату.

- `UI.callback(name, handler, options?)` — клієнтський вхід NUI за відомим контрактом. Службові callbacks ядра UI реєструються з `{lifecycle=true}`: фокус, підтвердження екрана, відновлення сторінки й синхронізація годинника мають працювати незалежно від політики дій персонажа. Цей режим дозволений лише для локальних `ui-*` callbacks без domain operation; перевірки сесії та сторінки зберігаються. Ігрові callbacks проходять звичайну політику `Player.Actions`.
- `UI.serverCallback(name)` — адаптер NUI → сервер для серверної операції.
- `UI.requestServer(name, data, callback, metadata?)` — той самий маршрут для Lua-фіч.
- `UI.Requests.register(name, handler, options?)` — серверний handler; `done()`
  отримує фактичний `{ok=boolean,...}`. Незавершена невідома операція не стає успішною через таймаут.
- `metadata.isActive()` у серверного handler — перевірка актуальності відкладеної роботи.
- `UI.send(message)` — перевірений контракт повідомлення NUI; тости обробляє існуюча UI-система.

Не додавати незалежний retry HTTP/NUI у фічі. Запізнілий результат має належати
тому самому ID, гравцю й контексту. Форматування metadata повідомлень і
підтвердження надсилання належить фічі чату; transport не містить назв її операцій.

`client/core/ui/screens.lua` та `page-scope.lua` — єдині власники фокусу, екранів,
overlay guards, показу радара й ресурсів сторінки. `server/core/ui/screens.lua`
застосовує ізоляцію сторінки через `Dimension`.

- `UI.registerScreen(id, definition)` — поведінка сторінки, контракт визначає її політику.
- `UI.isScreenContextCurrent(context)` — fence для запізнілої роботи сторінки.
- `UI.acquireGameplayInput(token)` — виняткове введення; повторні leases того самого token рахуються.
- `UI.acquireGameplayControls(owner, controls)` — тільки визначені controls; камера/керування авто можуть залишатися доступними.
- `UI.consumeGameplayControl(s)` і `consumePausePress()` — поглинути той самий натиск після закриття дії.
- `UI.blockGameplayControlsWithCamera()` — фічі не дублюють список controls камери.
- `UI.controlKey(control, fallback)` із `control-labels.lua` — поточна клавіша з native,
  включно зі спеціальними клавішами. Невідомий glyph дає fallback, а не `b_...` у UI.
- `UI.bindingKey(command)` — назва власного `RegisterKeyMapping` через `key-bindings.lua`.

## Персональні результати дій

`Player.ActionFeedback` (`server/core/player/action-feedback.lua`) має спільні
правила для персональних сповіщень про результати дій:

- `roleplayEnabled(player)` читає налаштування поточного підключення.
- `validate(details)` перевіряє `type`, непорожні `title/message` й межі контракту.
- `publish(player, characterId, id, details)` надсилає результат тільки цьому
  гравцю, якщо персонаж той самий і активний екран `game`.
- `publishIfHidden(...)` застосовує ті самі перевірки та додатково вимагає
  прихованого RP.

Фіча володіє фактом успіху/невдачі та текстом причини. Чат зв'язує результат зі
стабільним ID canonical-повідомлення; повтор операції не породжує новий toast.
Ядро не визначає невдачу за текстом і не фільтрує доставку повідомлень чату.

`client/core/ui/action-feedback.lua` приймає тільки серверне джерело `65535`,
перевіряє поточного персонажа й відкидає повідомлення під час завантаження.
Кеш останніх 128 ID прибирає дублікати; зміна персонажа очищує його.
Контракт події, межі розмірів і кешу задані в `shared/ui/contracts.json`.
Відображення використовує загальне `ui:notification`.

## Підтвердження

`server/core/ui/confirmation-requests.lua`: `ConfirmationRequests.register`,
`create`, `cancel`, `cancelForPlayer`. Ядро володіє адресатом, timeout, hold,
перевіркою сесій і доставкою. `validate` і `complete` належать фічі.

Нок скасовує підтвердження через адаптер у `features/injuries/interactions.lua`.
Ядро не підписується на доменні події ушкоджень. Клієнтський адаптер живе в
`client/core/ui/confirmation-requests.lua`. Проста модалка підтвердження NUI й
міжгравцевий запит згоди — різні механізми з різними учасниками; не створювати
третій паралельний механізм для конкретної кнопки.

## Анімації й фізичні переривання

`client/core/animations/service.lua` не містить клавіш і назв дій.

- `Animations.isAvailable(ped, options?)` — локальний живий виконавець без
  транспорту, climbing/melee, фізичного падіння й несумісного водного стану.
- `isFalling(ped)` — одночасно `IsPedFalling` та `IsEntityInAir`: анімації на землі
  можуть коротко давати Falling, тому один прапорець не є доказом падіння.
- `isPhysicsActive(ped)` — ragdoll або справжнє падіння.
- `requireGrounded=true` — суворі умови початку наземної пози; не застосовувати
  до її кожного кадру, бо це знову спричинить смикання переходів.
- `allowRagdoll=true` — лише підготовка ресурсів під час ragdoll; це не дозвіл
  програвати анімацію поверх фізики. `allowShallowWater=true` не дозволяє плавання.
- `acquire(ped, owner, onStop)` — один власник; новий скасовує попереднього.
- `scope:load(kind, name, alive)` — coroutine, timeout, спільні посилання на assets.
- `scope:play(...)` перевіряє доступність clip через `GetAnimDuration`.
- `maintainMovement`, `maintainAnimation`, `blockAmbient`, `setPlaybackRate` —
  обслуговування лише власних clipsets/tasks. Відновлення held-пози поступається фізиці.
- `scope:release()` та `Animations.stopAll()` — ідемпотентне очищення.

`client/core/animations/poses.lua` містить `Animations.Poses.neutralStanding` —
спільний профіль нерухомої пози для створення персонажа, фотостудії й інвентаря.
Каталог не володіє ped або таймерами: завантаження, застосування та очищення
виконує власник презентації через animation scope або наявний presentation lifecycle.

Ядро не примушує ragdoll від кожного контакту зі стіною й не знімає захист іншої системи.
При наїзді/ударі факт запуску фізики залишається поведінкою GTA та профілю дії.
У ноку фіча `Stance.force` відновлює повзання після завершення фізики.

## Захист і presentation

`Player.Protection.acquire(owner, {noRagdoll?})` повертає release. Причини складаються;
звільнення однієї не відключає захист іншої. `setCanRagdoll` враховує чинні leases.
Не викликати `SetPlayerInvincible(false)` у завершенні довільної фічі.

`Presentation.start/update/stop(owner, ...)` — камери, пози й facial preview.
`Presentation.Portrait.start/frame/rotate/stop/isActive` володіє локальним clone
для інвентаря. Модель проєктується в нормалізовані межі NUI й обертається незалежно
від ігрової камери; камера й оригінальний ped не змінюються.
Подробиці — [інвентар](../inventory.md).
`UI.createScreenScope` володіє презентацією сторінки, захистом та environment override.
Preview-ped і звичайна локомоція — різні lifecycles. `CharacterSession.begin/clear/loading`
відокремлює зміну персонажа від повторного застосування його зовнішності.

## Меню, наведення й приціли

- `ContextMenus.register` — контекст, відкриття, maxDistance/getTargetEntity,
  `distanceMode`, `sessionKey`, presentation. `canAct/activeTarget` повторно перевіряють дію.
- `ContextMenus.isTargetInRange` — спільна перевірка цілі, включно з bounds транспорту.
- `registerContextProvider` — внесок фічі в контекст меню.
- Реєстр пунктів/категорій NUI живе в `src/UI/core/context-menu`; фіча реєструє
  стабільні ID, policies і handler. Обране зберігає лише ID через user settings.
- `Targeting.registerProvider/resolve/setTarget/getTarget` — визначає ціль;
  `hasClearPath` не замінює серверні перевірки.
- `Reticles.register/update/getState` — визначає представлення прицілу;
  controller фічі передає його в NUI. Registry не виконує дії з транспортом.
- `Minigames.register/start/cancel/getState` — тип гри, сесія, введення,
  результат і HUD. Зняття реєстрації активного типу скасовує сесію повністю.

Disposer стосується саме своєї реєстрації. Його повторний виклик не повинен
видаляти новий handler з тим самим ID. Скасування по ID не скасовує іншу сесію.

## Сервер: state, ownership і голос

`Player.State` — namespaced state bags; вибраний персонаж визначається сервером.
`Player.Ownership` — резервування account/character, перевірка dev mode,
звільнення на disconnect. Навіть у dev mode один персонаж не має двох власників.
`Player.Context.getPlaying(player)` — поточний connection і вибраний персонаж
зі статусом playing на екрані `game`; повертає `character, connection` або `nil`.
Не кешує DTO. Перевірки конкретної дії, місця в транспорті, цілі й відстані
залишаються у фічі. Повторна перевірка після асинхронної роботи обов’язкова.
`Player.Identity` — знімок ідентичності та видиме ім’я через знайомства.
`Dimension` — routing buckets і збереження фізики транспорту при зміні виміру.

`Voice.registerRoute/setContext/setRestriction/clearRestriction/getState` —
маршрути й складені обмеження. `core/voice/channels.lua` — native канали Enhanced.
Фіча proximity вирішує, коли голос доступний і в якому bucket; ядро не містить
майбутньої реалізації рацій чи сервісу мутів. Детальніше: [voice.md](../voice.md).

## Сервіс, події й надійна доставка

`ServiceClient.Core.Client.execute` — middleware/auth, HTTP timeout і результат;
не викликати `PerformHttpRequest` безпосередньо у gameplay-фічах.

`Server.Events.register(type, handler)` повертає disposer. `dispatch` завершує
callback один раз і нормалізує виняток. Runner володіє poll/ack, поколінням і backoff.

`Core.Synchronization.register(options)` — startup GET + service events;
новіша подія має пріоритет над старим HTTP. Повертає disposer, який звільняє
startup/retry timers та event registration. Фіча задає `apply`, API path і формат.

`Core.Outbox` — спільна durable черга server → service:

- `register(owner, sample)` — фіча збирає доменні значення; disposer не чіпає заміну.
- `stage(kind, key, characterId, data, observedAt?)` — актуальний snapshot за ключем.
- `append(...)` — незмінний факт зі стабільним ID/часом; повтор не створює інший факт.
- `forEach(kind, characterId?, callback)` — копії знімків одного персонажа або
  всіх персонажів заданого виду. Callback може ставити нові записи в чергу.
  Завершення перерваних сесій належить `features/synchronization/characters.lua`,
  транспорт черги не інтерпретує доменні поля.
- `peek`, `forEach` — доступ до ще не доставлених даних; `forEach` передає копії.
- `collect`, `flush`, `checkpoint`, `now` — доставка й час черги.

Інтервал надсилання — 60 с, збір — 1 с; пакет до 4096 змін і приблизно 8 MiB
закодованих елементів. Дані видаляються лише після валідних ACK усіх елементів.
Пізній ACK старого snapshot не стирає новіший. KVP відновлює недоставлені зміни
після рестарту. Outbox не є дублем БД і не замінює валідацію C# handlers.

Журнал v2 має окремий KVP-ключ на запис. Checkpoint записує лише змінені ключі
через `SetResourceKvpNoSync` / `DeleteResourceKvpNoSync` і завершується одним
`FlushResourceKvp`; чистий checkpoint не виконує I/O. Payload після checkpoint
вивільняється з індексу в пам’яті й читається з диска на вимогу. У RAM залишаються
метадані й індексована мінімальна купа за часом: зміна ключа та вибір наступного
факту не вимагають сортування всієї черги. При тривалій недоступності сервісу
зростають дисковий журнал і індекс; непідтверджені факти не викидаються.

Накопичений хвіст після успішного ACK продовжує надсилатися через 1 с,
по одному запиту за раз; при помилці зберігається інтервал повтору 60 с.
Попередній журнал v1 переноситься одноразово при запуску: старий ключ видаляється
лише після durable flush нових записів. Перерваний перенос можна повторити.
Старіший явно датований snapshot не замінює новіший, а пізній ACK не видаляє
зміненого ключа.

Семантика запису і flush: [офіційна реалізація server KVP](https://github.com/citizenfx/fivem/blob/master/code/components/citizen-server-impl/src/ServerKVScriptFunctions.cpp).

`core/persistence/snapshots.lua` — локальні snapshot через
`Volia.Persistence.Snapshots.read/write/delete(owner, id)`. Окремі ключі KVP
не залежать від підтверджень Outbox. Фіча володіє форматом, версією namespace
і моментом запису; ядро виконує серіалізацію та перевіряє пошкоджені дані.
Повна історія активного поранення використовує цей механізм, тоді як Service
зберігає відібрані адміністративні факти протягом 7 днів.

`core/auth/*.js` — TOTP та шифрування ключа. Налаштування акаунта й доступ до
гри вирішує фіча 2FA; секрет не входить до публічного snapshot налаштувань.

## Асети

У `volia-assets/client/core/map.lua` — профілі карти й radar layout.
Стандартну смугу HP малює GTA без підміни її значення через Scaleform.
`DisplayRadar` належить UI manager `volia`. Цей ресурс незалежний від
`Clock`, `UI` та інших Lua-об’єктів основного ресурсу.

### Стан транспорту

`Volia.Vehicle.State` централізує серверні записи та versioned snapshot/restore
для майбутнього сервісу транспорта. Native-адаптер і життєвий цикл replay
розташовані в `client/core/vehicle`. Докладний контракт, секції та межі native
відтворення: [vehicle-state](../architecture/vehicle-state.md).
