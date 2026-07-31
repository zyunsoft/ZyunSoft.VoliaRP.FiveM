# ZyunSoft.VoliaRP.FiveM

## Збереження даних FiveM

Під час оновлення артефакту FiveM директорія `fivem/current` замінюється
повністю. Дані txAdmin зберігаються окремо в `txData/` у корені проєкту й
передаються txAdmin змінною середовища `TXHOST_DATA_PATH=/txData`. Тому профіль
txAdmin, база гравців і журнали не залежать від файлів артефакту FiveM.

Дані сервера розміщені в `txData/server`. Під час першого налаштування txAdmin
вкажіть `/txData/server` у полі **Data Location**, щоб використовувати наявні
ресурси та `server.cfg`.

## Розробка Client UI

Production-режим використовує зібрані файли ресурсу: `ui/index.html`.

```bash
make ui-client-dev
```

Команда запускає Vite через Traefik на `https://${UI_DEV_HOST}` і
перемикає `ui_page` ресурсу на цей URL. Після команди перезапустіть FiveM
server один раз. Далі зміни UI застосовуються через HMR без перезапуску ресурсу
чи перепідключення клієнта.

Щоб повернути локальну production-збірку:

```bash
make ui-client-prod
```

Після цього також перезапустіть FiveM server.
