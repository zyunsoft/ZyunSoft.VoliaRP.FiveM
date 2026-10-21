fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Інтеграція із сервісом Volia RP'
version '0.1.0'
node_version '22'

dependencies {
	'volia-assets',
	'volia-loadscreen',
	'spawnmanager',
	'screencapture',
}

shared_scripts {
	'shared/core/logger.lua',
	'shared/player/dimension.lua',
	'shared/player/character.lua',
	'shared/player/settings.lua',
	'shared/world/weather.lua',
	'shared/world/time.lua',
	'shared/world/air-alert.lua',
	'shared/world/online-count.lua',
	'shared/world/water-surfaces.lua',
}

server_scripts {
	'server/features/admin/photo-studio-capture-storage.js',
	'server/core/player/state.lua',
	'server/core/player/character-appearance.lua',
	'server/core/player/dimension.lua',
	'server/core/world/online-count.lua',
	'server/core/player/spawn-position.lua',
	'server/core/service/init.lua',
	'server/core/service/config.lua',
	'server/core/service/errors.lua',
	'server/core/service/response.lua',
	'server/core/service/pipeline.lua',
	'server/core/service/middlewares/common/service-auth.lua',
	'server/core/service/middlewares/common/rate-limit.lua',
	'server/core/service/middlewares/user/identity.lua',
	'server/core/service/middlewares/user/character/identity.lua',
	'server/core/service/middlewares/user/chain.lua',
	'server/core/service/middlewares/user/character/chain.lua',
	'server/core/service/middlewares/server/chain.lua',
	'server/core/service/client.lua',
	'server/core/service/events/registry.lua',
	'server/core/service/events/api/*.lua',
	'server/core/service/events/runner.lua',
	'server/features/player/character-creation-persistence.lua',
	'server/features/player/connection.lua',
	'server/features/player/character-position-persistence.lua',
	'server/features/admin/photo-studio.lua',
	'server/features/synchronization/time.lua',
	'server/features/synchronization/weather.lua',
	'server/features/synchronization/forecast.lua',
	'server/features/synchronization/air-alert.lua',
}

client_scripts {
	'client/core/player/state.lua',
	'client/core/ui/screens.lua',
	'client/features/synchronization/time.lua',
	'client/features/player/game-menu.lua',
	'client/features/player/hud.lua',
	'client/core/presentation/preview.lua',
	'client/features/player/idle-camera.lua',
	'client/features/player/appearance.lua',
	'client/features/player/clothing.lua',
	'client/features/player/clothing/catalog.lua',
	'client/features/player/spawn-surface.lua',
	'client/features/player/character.lua',
	'client/features/synchronization/weather.lua',
	'client/features/player/character-selection.lua',
	'client/features/synchronization/air-alert.lua',
	'client/features/player/character-creation.lua',
	'client/features/admin/photo-studio.lua',
}

files {
	'shared/player/starter-outfits.json',
	'ui/index.html',
	'ui/assets/*',
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'
