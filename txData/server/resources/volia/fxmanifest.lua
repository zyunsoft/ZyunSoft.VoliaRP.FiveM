fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

dependencies {
	'volia-assets',
	'volia-loadscreen',
	'screencapture',
	'spawnmanager',
}

shared_scripts {
	'shared/**/*.lua',
}

client_scripts {
	'client/core/player/appearance/common.lua',
	'client/core/player/appearance/settings.lua',
	'client/core/player/appearance/items.lua',
	'client/core/player/appearance/appearance.lua',
	'client/core/environment.lua',
	'client/features/world/time.lua',
	'client/features/world/weather.lua',
	'client/features/interface/branding.lua',
	'client/features/interface/controls.lua',
	'client/features/interface/hud.lua',
	'client/features/interface/map.lua',
	'client/features/player/spawn.lua',
	'client/features/player/characters/pose.lua',
	'client/features/player/characters/camera.lua',
	'client/features/player/characters/selection.lua',
}

server_scripts {
	-- Порядок core важливий: залежності створюються зверху вниз.
	'server/core/logger.lua',
	'server/core/player/identifiers.lua',
	'server/core/player/state.lua',
	'server/core/dimensions/manager.lua',
	'server/core/dimensions/environment.lua',
	'server/core/service/init.lua',
	'server/core/service/config.lua',
	'server/core/service/errors.lua',
	'server/core/service/response.lua',
	'server/core/service/pipeline.lua',
	'server/core/service/middlewares/common/service-auth.lua',
	'server/core/service/middlewares/player/identity.lua',
	'server/core/service/middlewares/player/rate-limit.lua',
	'server/core/service/middlewares/player/chain.lua',
	'server/core/service/middlewares/server/chain.lua',
	'server/core/service/client.lua',
	'server/core/service/events/registry.lua',

	-- API-методи подій не залежать один від одного.
	'server/core/service/events/api/*.lua',

	-- Конкретні типи вимірів визначаються фічами.
	'server/features/dimensions/main.lua',
	'server/features/dimensions/personal.lua',
	'server/features/dimensions/shared.lua',
	'server/features/world-time.lua',
	'server/features/world-weather.lua',

	-- Фічі підключення завантажуються явно: порядок важливий для життєвого циклу гравця.
	'server/features/connecting.lua',
	'server/features/player/phase/manager.lua',
	'server/features/player/phase/initial.lua',
	'server/features/player/characters/selection.lua',
	'server/features/player/phase/environment.lua',
	'server/workflows/player/session.lua',

	-- Runner має бути останнім: він запускає обробку після реєстрації всіх методів.
	'server/core/service/events/runner.lua',
}

files {
	'ui/index.html',
	'ui/assets/*',
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'
