fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

client_script 'client/ZyunSoft.VoliaRP.FiveM.Client.net.dll'
server_script 'server/ZyunSoft.VoliaRP.FiveM.Server.net.dll'

-- ui-mode: prod
ui_page 'ui/index.html'

files {
    'client/*.dll',
    'ui/index.html',
    'ui/assets/*'
}
