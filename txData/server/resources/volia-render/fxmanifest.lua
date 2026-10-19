fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Рендер сценарії Volia RP у WebP'
version '0.2.0'
node_version '22'

dependencies {
    'volia',
    'volia-assets',
    'screencapture'
}

shared_scripts {
    'shared/scenarios.lua',
    'scenarios/*/scenario.lua'
}

ui_page 'ui/index.html'

files {
    'ui/index.html',
    'ui/assets/*'
}

client_scripts {
    'client/interface.lua',
    'client/world.lua',
    'client/actor.lua',
    'client/subjects/registry.lua',
    'client/subjects/entity.lua',
    'client/subjects/ped.lua',
    'client/subjects/vehicle.lua',
    'client/subjects/prop.lua',
    'client/camera.lua',
    'client/capture.lua',
    'client/runner.lua',
    'client.lua'
}

server_scripts {
    'server/files.js',
    'server.lua'
}
