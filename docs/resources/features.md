# Межі фіч

[Архітектура](README.md) · [Ядро й API](core.md) · [Кожен модуль](modules.md)

Кожна фіча володіє правилами своєї дії, її станом і повторною перевіркою контексту.
Спільні механізми не повинні реалізовуватися вдруге локально. Назви каталогів нижче
відносні до `volia`; відповідні UI-модулі лежать у `src/UI/features`.

## Підключення, сесія, вибір і створення персонажа

**Модулі:** `server/features/player/connection.lua`, `session.lua`,
`character-selection.lua`, `character-creation-persistence.lua`;
`client/features/player/character-selection.lua`, `character-creation.lua`, `spawn*.lua`.

- Connection читає ідентифікатори й отримує доменний snapshot користувача із сервісу.
- `Ownership` з ядра резервує підключення/персонажа; dev mode не дозволяє двом клієнтам грати одним персонажем.
- Selection володіє фазами selection/creating/editing/entering-game, а не фокусом NUI.
- Server preview зв’язаний із character ID та request ID, play очікує підтверджений спавн.
- Створення має свій persistence lifecycle й operation ID. Перегляд не резервує персонажа як активного гравця.
- КД переходів, preview й token bucket змін зовнішності використовують `Cooldowns`.
- Spawn володіє завантаженням колізій/пошуком поверхні й скасовує попереднє покоління.
  Перевірка поверхні тут не є дублем перевірки анімацій: spawn може стабілізувати персонажа до gameplay.

**Перевіряти:** два клієнти одного акаунта; зайнятий персонаж; завершення створення;
повернення до вибору з ООС; заміна моделі; старий preview-ready; рестарт під час входу.

## Зовнішність і одяг

**Модулі:** server `core/player/character-appearance.lua`, `character-visual-state.lua`;
client `features/player/appearance*.lua`, `character-appearance.lua`, `clothing*.lua`.

Серверне ядро валідовує/публікує значення та ревізії. Клієнтські фічі знають
конкретні GTA native для face/hair/overlays/tattoos/components/props. Preview має
окрему власність і повертає appearance при виході. Покоління асинхронного застосування
не повинно пережити заміну ped/персонажа. Діагностика й експорт каталогів не є repair loop.

Відомі симптоми Enhanced — зелені віддалені overlays і відмінні текстури — не вважаються
виправленими архітектурною чисткою. Потрібні readback native, точний build і два клієнти.
Не додавати постійне повне повторне застосування appearance без встановленої причини.

## Чат та ідентичність

**Модулі:** `features/player/chat.lua` з обох боків, серверний
`chat-acquaintance-resolver.lua`, ядро `Player.Identity`, NUI chat renderer.

Chat визначає canonical message, RP-дію, rollback і видимого автора. Тільки сервер
визначає ім’я/незнайомця, результат TRY та право відкату. Інші фічі викликають
`Chat.publishAction` / `Chat.notice`, не збирають власний author envelope.
Клієнт чату володіє JSON metadata свого повідомлення й ACK; NUI transport цього не знає.
Антиспам використовує спільний token bucket. Повідомлення системної дії не стає
звичайним повідомленням гравця, яке можна відкликати.

У NUI `chat-transient.ts` веде обмежену стрічку нових повідомлень при закритій формі;
архів залишається у `ChatHistory`. Режим і тривалість 3–60 с налаштовуються
через спільний user settings. [Поведінка й життєвий цикл](../hud-architecture.md#тимчасові-повідомлення-чату).

Автоматичні ME/DO/TRY позначає лише сервер через `serverRoleplay: true`.
Налаштування `chatServerRoleplayEnabled=false` приховує їх у всіх режимах
відображення, але доставка й обмежена історія зберігаються. Ручний RP не
фільтрується. `Chat.publishAction(..., options)` приймає `feedback` з
`type/title/message` для приватного підсумку, коли RP приховано; `false`
приглушує проміжний підсумок. Без явного feedback невдалий TRY має
загальне сповіщення. Для транспорту й ПМД TRY його приглушує, а завершальний
DO передає фактичну причину невдачі. `source/id` забезпечують ідемпотентність
повторної публікації. Фіча не перевіряє користувацькі налаштування й не
відправляє toast самостійно — це робить `Player.ActionFeedback`.

Пересадка має спільний результат для обох учасників: `seat-transfers.lua`
викликає `ActionFeedback.publish` зі стабільним ID операції та фактичною
причиною. `context.feedback=false` приглушує додатковий підсумок транспортної
відігровки. Учасники отримують по одному сповіщенню незалежно від видимості RP;
спостерігачі — лише звичайні proximity-повідомлення. Окремої клієнтської
події сповіщень пересадки немає.

**Перевіряти:** source повторно використано; старий serverSessionId;
повідомлення невідомого автора; duplicate operation; КД й закриття ООС/чату.

## Налаштування та 2FA

User settings належать акаунту. Server `features/player/user-settings.lua`
реєструє дозволені клієнту ключі; `clientSnapshot` не видає секрети.
Пасивний bootstrap snapshot обмежений спільним token bucket; користувацькі
оновлення проходять через спільний RPC і existing service use case.

Фіча `two-factor.lua` володіє enrollment/challenge/доступом до гри;
`core/auth/*.js` — TOTP та шифрування. QR рендериться в NUI. Секрети не
друкуються у звичайні діагностики. Деталі: [two-factor.md](../two-factor.md).

## Пози, спринт, вказування й бій

**Модулі:** `stance.lua`, `sprint-policy.lua`, `pointing.lua`, `combat.lua`, `ground-kick.lua`.

Stance визначає gesture/режим/переходи, а shared animation service — physical
availability, assets, ownership і task cleanup. Утримання пози не повинно
перезапускати animation поверх падіння або ragdoll. Суворий grounded gate
застосовується при початку пози; короткі перехідні locomotion flags на землі
не змушують персонажа вставати.

`Stance.force(owner, {skipEnter=true})` зберігає причину ноку через фізичне
переривання. Лише власник звільняє цю причину. Sprint policy — окрема точка
розширення; загальна система анімацій не знає, кому дозволено прискорення.

Ground kick має actor/target session і серверне підтвердження удару.
Дистанція — 2,2 м до центра ped; допуск наведення спільний для клієнта й сервера
(`Combat.groundKick.facingDot`). Перед анімацією персонаж повертається до цілі;
перешкоди, стан цілі, КД та одноразовий контакт перевіряються окремо.
Його перевірка, що **ціль** лежить, не замінюється `Animations.isAvailable()`:
виконавець повинен стояти, а ціль — лежати/бути в ragdoll.
Деталі: [пози](../player-stances.md), [вказування](../pointing.md).

## Ушкодження, нок і ПМД

**Модулі:** `features/injuries/{state,damage,sources,history,interactions}.lua` на сервері,
client `features/injuries/{state,interactions}.lua`, `shared/player/{injuries,damage-sources,damage-history}.lua`.

Server state володіє епізодом, HP свідомості, дедлайном і recovery; damage/sources
об’єднують доказ ушкодження з виконавцем/зброєю/транспортом. History упаковує факти
й reference для сервісу; доставкою займається Outbox. Це не журнал усього світу.

ПМД має одну сесію виконавця й резервування цілі. Escape скасовує всю операцію до
commit. Для скасованої ПМД немає розіграшу успіху чи RP-повідомлення завершення.
Окремого 30-секундного КД невдалої ПМД у взаємодіях немає: використовується
спільний `injuries:interaction` на старті. Нок скасовує інші підтвердження через
`ConfirmationRequests.cancelForPlayer`, викликаний саме фічею ушкоджень.

Перевірки groundContext потрібні і для іншого персонажа та включають правила
медичної допомоги; вони не є конкурентним ядром локальних анімацій.
Деталі: [damage-history](../architecture/damage-history.md), [рев’ю ушкоджень](../reviews/2026-10-29-injuries.md).

## Транспорт

**Модулі:** обидва `features/vehicle`, спільні `shared/player/vehicle*.lua`.

| Частина | Власна відповідальність | Спільні системи |
| --- | --- | --- |
| provider/policies | Managed/external транспорт, розширювані права дій | Character identity, серверна авторизація |
| entry/seats | Найближче місце, actual occupant, task timeout і прямий fallback | ContextMenus range, КД, спільна операція |
| seat-transfers | Згода, резервування місць, проміжне місце, actual result | ConfirmationRequests, Minigames, введення |
| engine/locks | Бажаний стан двигуна, lock policy, підтвердження, звук | КД, server validation, RP chat |
| seatbelt/impact | Пасок кожного пасажира, блок виходу, native ejection | Protection, UI input, authoritative стан |
| maneuvers | Операція перевертання/штовхання, чинність виконавця, завершення | Animations, Minigames, КД, Chat |
| placement/push-physics | Геометрія безпечної постановки, фізика, network owner | Доменні API Vehicle; це не універсальне animation ядро |
| hud-state/hud | Читання стану, формат, показ водію | Player HUD та контракт NUI |
| presentation/chat | Узагальнені назви транспорту й RP-тексти | Identity/Chat |

Сервер перевіряє actual seat/engine/lock стан до успішного результату.
Клієнт не підтверджує фізичний результат лише через дозвіл політики.
Вихід/краш/нок водія не повинні залишати freeze, локальний lock або права старого owner.

Залишені явні заглушки: випадкові результати деяких policies, fuel 48/65 у HUD,
external provider без сервісу транспорту. Це не фактичне пальне чи реальна ownership-БД;
нова механіка не повинна вважати заглушку надійними даними.
Деталі: [vehicle-actions.md](../vehicle-actions.md), [HUD](../hud-speedometer.md).

## Зони, HUD, наведення й меню

Зони мають серверний provider/state/damage і клієнтські state/address/ghost/debug.
Provider знає полігони; state визначає тип/пріоритет; damage застосовує захист;
ghost володіє frame-scoped парами колізій, не глобальним вимкненням колізій світу.
Зміна зони публікує повідомлення через Chat. [Зони](../gameplay-zones.md).

HUD/compass читають існуючі стани й user settings, не створюють власні збереження.
Targeting scanner збирає raycast; providers класифікують ціль; Reticles обирає
presentation; context-menu фічі відкривають різні корені. Перевірка дистанції меню
повторюється на відкритті, під час показу і перед виконанням.
[Меню](../context-menus.md), [наведення](../interaction-targeting.md), [HUD](../hud-architecture.md).

## Синхронізація

`features/synchronization/characters.lua` збирає актуальні позиції, vitals і інтервали
сесій у Outbox, а не надсилає окремі запити на кожну фічу. При reconnect дані
ще не доставленої черги мають пріоритет над старим snapshot сервісу.

Weather/forecast/air-alert використовують `Core.Synchronization` для initial snapshot
і подій. Time має періодичну корекцію часу — це інша семантика, ніж bootstrap+
event subscription; механічно замінювати її одноразовим snapshot не можна.
Клієнтські time/weather адаптери застосовують native й owner-scoped presentation overrides.
[Збереження стану](../character-position-persistence.md).

## Оператор, фотостудія й каталоги

Server operator registry авторизує через txAdmin; самі дії належать фічам.
Recreate-character чекає service result і перевіряє operation fence перед зміною UI.
Фотостудія володіє capture/експортом і поверненням до персонажа, presentation —
через core. КД знімків спільний: 1500 мс звичайний, 250 мс batch; нове вікно
визначає прийнятий кадр, тому перехід у batch не обходить щойно початі 1500 мс.

Catalogs registry володіє checkpoint/yield/cancel/cleanup/доставкою; фіча character
реєструє збір конкретних GTA-параметрів. Додавання каталогу транспорту не потребує
нової адмінської команди чи копії механізму експорту.

## Асети й loadscreen

Профілі островів/кораблів/IPL у `volia-assets/client/features/world/map` декларативно
підключають мапу через `Map`. `interface/controls` володіє свідомим `DisplayHud(false)`;
ручна кінематографічна камера відділена від заборони idle-камери.
Базовою видимістю радара керує UI manager основного ресурсу; смугу HP малює GTA.

`volia-loadscreen` не містить gameplay або роботи з БД. Його progress — native
load progress; очікування персонажа після входу належить UI lifecycle основного ресурсу.
