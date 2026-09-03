fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

dependencies {
	'volia-assets',
	'bob74_ipl',
	'cayo-perico-ultimate',
	'screencapture'
}

shared_scripts {
	'shared/**/*.lua',
}

client_scripts {
	'client/**/*.lua',
}

server_scripts {
	-- Порядок core важливий: залежності створюються зверху вниз.
	'server/core/logger.lua',
	'server/core/player-identifiers.lua',
	'server/core/service/init.lua',
	'server/core/service/config.lua',
	'server/core/service/errors.lua',
	'server/core/service/response.lua',
	'server/core/service/state/init.lua',
	'server/core/service/state/store.lua',
	'server/core/service/state/registry.lua',
	'server/core/service/state/player.lua',
	'server/core/service/pipeline.lua',
	'server/core/service/api/common/middlewares/service-auth.lua',
	'server/core/service/api/player/middlewares/identity.lua',
	'server/core/service/api/player/middlewares/rate-limit.lua',
	'server/core/service/api/player/middlewares/chain.lua',
	'server/core/service/api/server/middlewares/chain.lua',
	'server/core/service/client.lua',
	'server/core/service/events/health.lua',
	'server/core/service/events/registry.lua',
	'server/core/service/state/receiver.lua',

	-- API-методи подій не залежать один від одного.
	'server/core/service/events/api/*.lua',

	-- Фічі завантажуються до runner, але між собою порядку не потребують.
	'server/features/**/*.lua',

	-- Runner має бути останнім: він запускає обробку після реєстрації всіх методів.
	'server/core/service/events/runner.lua',
}

files {
	'ui/index.html',
	'ui/assets/*',
	'ui/loading/*'
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'

loadscreen 'ui/loading/index.html'
-- loadscreen_manual_shutdown 'yes'
