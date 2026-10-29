fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Асети, профілі мапи, керування й брендування Volia RP'
version '0.1.0'

dependencies {
    'bob74_ipl',
    'cayo-perico-ultimate',
}

client_scripts {
    'client/features/interface/idle-camera.lua',
    'client/features/interface/branding.lua',
    'client/features/interface/controls.lua',
    'client/core/map.lua',
	'client/core/map-health.lua',
    'client/features/world/map/los-santos.lua',
    'client/features/world/map/cayo-perico.lua',
    'client/features/world/map/casino-roof.lua',
    'client/features/world/map/prison.lua',
    'client/features/world/map/terminal-boat.lua',
    'client/features/world/map/cargo-ship.lua',
    'client/features/world/map/port-cargo-ship.lua',
    'client/features/world/map/port-turquoise-ship.lua',
    'client/features/world/map/terminal-container-ship.lua',
    'client/features/world/map/elysian-island-freighter.lua',
    'client/features/world/map/elysian-island-port.lua',
    'client/features/world/map/palmer-taylor-power-station.lua',
    'client/features/world/map/heist-yacht.lua',
    'client/features/world/map/paleto-bay-yacht.lua',
    'client/features/world/map/kortz-center.lua',
    'client/features/world/map/aircraft-carrier.lua',
    'client/features/world/map/aircraft-carrier-zancudo.lua',
}

files {
    'stream_enhanced/**/*.ytyp'
}

data_file 'DLC_ITYP_REQUEST' 'stream_enhanced/**/*.ytyp'

this_is_a_map 'yes'
