fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Інтеграція із сервісом Volia RP'
version '0.1.0'

shared_scripts {
	'shared/core/logger.lua',
	'shared/player/state.lua',
}

server_scripts {
	'server/core/player/state.lua',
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
}

files {
	'ui/index.html',
	'ui/assets/*',
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'
