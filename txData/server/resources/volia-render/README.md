# Volia preview generator

Dev-ресурс для пакетної генерації WebP-прев’ю предметів, транспорту, ped-моделей
та зон їхнього тіла. Ресурс ніколи не змінює `PlayerPedId()`: для зйомки він
створює окремий локальний entity і гарантовано видаляє його після job, помилки
або перезапуску ресурсу.

## Збірка й запуск

1. Зберіть NUI: `make ui-render-build`.
2. Один раз при старті сервера запустіть асети: `ensure volia-assets`.
3. Запустіть залежність захоплення кадру: `ensure screencapture`.
4. Запустіть ресурс: `ensure volia-render`.
5. Меню відкриється автоматично після готовності NUI. Повторно його можна
   відкрити командою `/volia_preview_menu` або клавішею F7.

NUI має власний TypeScript + Alpine + Tailwind entrypoint у `src/RenderUI/`.
Збірка записує готові файли до `txData/server/resources/volia-render/ui/`; ці
файли не редагуються вручну.

`volia-assets` навмисно відділений від логіки й не повинен рестартуватися під
час генерації: так YMAP, моделі та texture replacement не вивантажуються, коли
перезапускається `volia` або `volia-render`.

Для тимчасового збору параметрів зовнішності з клієнта доступна команда
`/volia_log_appearance_catalog`. Вона виводить у серверний лог каталоги волосся,
бороди та брів разом із metadata. Це діагностична команда для підготовки seed-
даних, а не частина ігрового runtime.

## Межі відповідальності

`client/runner.lua` керує lifecycle job і скасовує застарілі асинхронні кроки
через generation token. Під час `restart` клієнт і сервер завершують власний
стан локально, без перехресних мережевих callback-ів чи GTA-native’ів у
`onClientResourceStop`. `client/subjects/` володіє створенням і видаленням
об’єкта. `world`, `camera`, `capture` та `actor` відповідають лише за власну
ділянку. Сценарій описує предметний зміст: конфігурацію суб’єкта, ракурс,
зовнішній вигляд, каталог і застосування одного варіанта.

Доступні адаптери:

- `ped` — локальний ped для одягу, волосся, обличчя й зон тіла;
- `vehicle` — локальний транспорт;
- `prop` — локальний предмет.

Новий адаптер реєструється через `VoliaRegisterPreviewSubject(type, adapter)` і
обов’язково реалізує `create(settings)` та `cleanup(subject)`.

## Контракт сценарію

```lua
VoliaRegisterPreviewScenario({
    id = 'example_prop',
    label = 'Приклад предмета',
    subject = {
        type = 'prop',
        model = 'prop_cs_cardbox_01',
        position = { x = -1037.5, y = -2737.5, z = 20.05, heading = 0.0 },
        streaming = { timeoutMs = 15000 }
    },
    camera = function(subject) ... end,
    capture = function(entity, item, subject) ... end,
    prepare = function(entity, subject) ... end,
    catalog = function(entity, subject) return { ... } end,
    apply = function(entity, item, subject) ... end,
    cleanup = function(entity, subject) ... end
})
```

Для частини тіла сценарій `ped` обирає відповідну кістку у `camera`, наприклад
`VoliaPreviewPed.cameraTarget(subject.entity, 31086)` для голови. Для одягу,
транспорту й prop підходить той самий lifecycle:

`create → prepare → catalog → apply → enforce → capture → crop → save → cleanup`

`metadata` каталогу передається між клієнтом і сервером та обмежена 16 KiB на
елемент. Валідатор `validate(item)` виконується в захищеному server-side
контексті й має повертати саме `true` для дозволеного елемента.

Перед job очищуються тільки `scenarios/<id>/images/*` і manifest цього самого
сценарію. `manifest.json` містить `category`, `gender`, `id`, `metadata` та
шлях до зображення.
