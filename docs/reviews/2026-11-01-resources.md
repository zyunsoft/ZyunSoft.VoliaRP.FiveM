# Архітектурне рев’ю ресурсів — 01.11.2026

## Обсяг

Власні `volia`, `volia-assets`, `volia-loadscreen`: склад маніфестів, межі core/features,
публічні API, введення/фокус, асинхронні операції, скасування, КД, синхронізація,
ідентичність і збереження. [Покажчик](../resources/modules.md) містить 193 власні
Lua/JS-модулі, включно з маніфестами; це inventory, а не 193 окремі runtime-перевірки.

Поглиблено перевірено поперечні потоки: зміна персонажа → preview/spawn → gameplay;
нок → поза/підтвердження/мінігра; UI → серверна дія → пізня відповідь;
Outbox → HTTP → ACK/рестарт; input binding → назва клавіші → меню/мінігра.
Домени решти фіч і точки розширення описано у [features.md](../resources/features.md).

Інтеграційні межі NUI, C# сервісу та сторонніх ресурсів перевірено за контрактами
й тестами. Це не новий построковий аудит усіх C# use cases, стороннього коду,
бінарних моделей або всіх UI-стилів. БД, міграції, артефакт Enhanced/Legacy й
конфігурацію живого сервера не змінювали. Попередні незакомічені зміни збережено.

## Виправлення

| Пріоритет | Знайдено | Що змінено | Доказ |
| --- | --- | --- | --- |
| P1 | Запізнілий reopen-character перевіряв user/character ID, але не життєвий цикл самої операції | Перед зміною UI/стану використовується серверний `operation.isActive()`; закрита операція не зачіпає нову сесію того самого акаунта/персонажа | `operator-recreation.spec.lua` |
| P2 | Зняття реєстрації типу мінігри залишало його активну сесію й input lease | Unregister скасовує всю сесію, викликає completion, знімає input; disposer ідемпотентний | `minigames.spec.lua` |
| P2 | Помилка поглинання controls при finish могла пропустити звільнення введення та domain completion | Незалежні кроки cleanup із журналюванням помилки; завершення викликається один раз | `minigames.spec.lua` |
| P2 | Некоректний `minimumDurationMs` перевірявся лише всередині активної мінігри | Спільна валідація до захоплення input, включно з NaN/infinity | `minigames.spec.lua` |
| P2 | Меню та мініігри дублювали частину перетворення native glyph; спеціальна клавіша могла стати `E` або `b_...` | Окремий `core/ui/control-labels.lua`, єдиний `UI.controlKey`; порядок завантаження закріплено контрактним тестом | `key-labels`, `minigames`, context-menu suites, `ui-contracts.cjs` |
| P2 | Selection містив власний timestamp КД і окремий token bucket appearance | Використовуються `Cooldowns.try/remaining/take`; серверний preview має єдине вікно; логічні фази залишені у фічі | `player-ownership`, `character-creation-persistence`, `cooldowns` |
| P2 | Фотостудія зберігала власний `lastCaptureAt` | Спільний серверний КД `photo-studio:capture`; 1500 мс single / 250 мс batch, без обходу вікна зміною типу кадру | `photo-studio.lua` |
| P2 | Запит bootstrap user settings міг необмежено породжувати відповіді | Authenticated snapshot використовує спільний token bucket 3 burst / 1 за секунду; пасивний bootstrap не спамить тостами | `user-settings-server.spec.lua` |
| P2 | Старий disposer Outbox видаляв новий provider із тим самим ім’ям | Реєстрації мають власну identity; очищення торкається тільки свого provider | `character-position-persistence.lua` |
| P2 | Service events не повертали owned disposer; snapshot synchronizer не мав явного звільнення таймерів/підписки | Registry повертає disposer; Synchronization звільняє startup/retry/event, ігнорує пізній HTTP після dispose | `service-event-registry`, `synchronization`, `service-events-runner` |
| P2 | Core підтверджень містив реакцію на доменну подію ноку | Загальний `cancelForPlayer`; виклик належить фічі ушкоджень, core не знає її події | `confirmation-requests`, `injuries-server` |
| P2 | NUI transport знав структуру metadata та назву операції чату | Серіалізація повідомлення й ACK належить client chat; операціями, повторами й результатами далі володіє transport | `chat-client`, `chat`, `ui-transport`, `ui-contracts.cjs` |
| P2 | Клієнтський вхід повідомлення чату не перевіряв server source на відміну від chat context/rollback | Повідомлення приймається лише з source 65535 | `chat-client.spec.lua`, включно з валідним envelope від локальної події |

## Що залишено у фічах свідомо

- Ціль ПМД/удару, ground context іншого ped, seat selection, швидкість авто,
  placement і push physics — доменні правила, не загальне animation ядро.
- TTL серверного дозволу, очікування native/реплікації, heartbeat та debounce
  повторних логів — не дублі користувацького КД.
- Повторні перевірки сервером дистанції й стану — межа довіри, а не зайва
  копія клієнтського `ContextMenus.isTargetInRange`.
- Окремі runtime `volia-assets` і `volia` не можуть мати обов’язкову залежність
  від однієї Lua-таблиці `Volia.Clock`/`UI`. Взаємодія проходить через події ресурсів.
- Time коригується періодично; weather/forecast/air-alert отримують snapshot і
  події. Механічне об’єднання різних протоколів прибрало б потрібну поведінку.
- Схожий локальний helper з кількох рядків не виноситься в універсальний framework,
  якщо спільної семантики/власності в нього немає.

## Документація

- [Вхідна карта](../resources/README.md), посилання також у root README та README ресурсу.
- [Core API та правила володіння](../resources/core.md).
- [Межі кожної групи фіч і доменні сценарії](../resources/features.md).
- [Всі власні модулі](../resources/modules.md).
- Актуалізовано вступ контекстних меню та опис physical interruptions у позах.

## Перевірки

До змін: **95 Lua checks passed**.
Після блоків запускалися відповідні набори тестів; додано regression cases для
stale registrations, disposal, closed operations, source чату, підказок клавіш,
скасування підтверджень і native cleanup failure.

Після змін:

- Повний прогін: **96 Lua checks passed**, включно із синтаксисом власних Lua-модулів.
- `node tools/tests/ui-contracts.cjs` — контракти, manifest paths/order,
  coverage callback/operation та відсутність обходу NUI bridge.
- `node --test tests/node/totp.test.cjs tests/node/two-factor-crypto.test.cjs` — **5 passed**.
- `yarn test:ui` — **81 passed**.
- `yarn test:controllers` — пройшли character creation, character selection та photo studio.
- `git diff --check`; локальні посилання в новій документації.

Браузерний дизайн у цьому проході не змінювався; live-сервер не перезапускали.

## Межі доказів та ручна перевірка

Lua тести виконуються у Fengari із заміненими GTA native. Вони доводять
керування власністю, станами, callback та скасуванням, але не поведінку рушія.

1. Два клієнти: preview/створення/перемикання; зайнятий персонаж; голос у
   правильному вимірі; зовнішність віддаленого гравця.
2. Присід/повзання: падіння з висоти, наїзд, удар, нок; фізика завершується
   раніше за відновлення примусового crawl; green protection зберігається.
3. Транспорт: зникнення/нок водія, міграція owner, чужий учасник у сидінні,
   удар під час push/flip, slope/вузьке місце, resource restart, безпечне відпускання.
4. Синхронізація: restart сервісу/ресурсу, reconnect до ACK, пакет у польоті;
   немає очищення новішого стану або лікування перезаходом.
5. UI: скасувати ПМД/мінігру/підтвердження одним натиском без відкриття паузи;
   перевірити спеціальні й перепризначені клавіші.

Симптоми Enhanced (зелені overlays, розбіжності текстур), стан радара/смуги HP
і `Loop0::OnUpdate: Many functions in the queue` не оголошуються усуненими цим
рев’ю. Для черги потрібен клієнтський profiler і момент відтворення; кількість
викликів або FPS на реальних клієнтах у цьому проході не вимірювали.

Випадкові permission policies транспорту й fuel 48/65 поки залишаються явними
продуктовими заглушками. Нова реалізація прав/пального повинна замінити їх через
провайдери домену, не вбудовуватися у спільне ядро.
