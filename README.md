# ZyunSoft.VoliaRP.FiveM

## Збереження даних FiveM

Під час оновлення артефакту FiveM директорія `fivem/current` замінюється
повністю. Дані txAdmin зберігаються окремо в `txData/` у корені проєкту й
передаються txAdmin змінною середовища `TXHOST_DATA_PATH=/txData`. Тому профіль
txAdmin, база гравців і журнали не залежать від файлів артефакту FiveM.

Дані сервера розміщені в `txData/server`. Під час першого налаштування txAdmin
вкажіть `/txData/server` у полі **Data Location**, щоб використовувати наявні
ресурси та `server.cfg`.
