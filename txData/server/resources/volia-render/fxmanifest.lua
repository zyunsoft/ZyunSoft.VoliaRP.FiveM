fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Рендер сценарії Volia RP у WebP'
version '0.2.0'
node_version '22'

dependency 'screencapture'

shared_scripts {
    'shared/scenarios.lua',
    'scenarios/*/scenario.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/style.css'
}

client_scripts {
    'client/interface.lua',
    'client/world.lua',
    'client/actor.lua',
    'client/subjects/registry.lua',
    'client/subjects/ped.lua',
    'client/camera.lua',
    'client/capture.lua',
    'client/runner.lua',
    'client.lua'
}

server_scripts {
    'server/files.js',
    'server.lua'
}
