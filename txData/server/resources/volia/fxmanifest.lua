fx_version 'cerulean'
game 'gta5'

author 'ZyunSoft'
description 'Volia RP'
version '0.1.0'

dependencies {
	'volia-assets',
	'bob74_ipl',
	'cayo-perico-ultimate'
}

shared_scripts {
    'shared/state/resource_definitions.lua',
    'shared/state/player_definitions.lua',
    'shared/state/contracts.lua'
}

client_scripts {
    'client/core/runtime/resource_lifecycle.lua',
    'client/core/state/store.lua',
    'client/core/interface/focus.lua',
    'client/core/world/player_guard/effect_registry.lua',
    'client/core/world/player_guard/effect_reconciler.lua',
    'client/core/world/player_guard/effects/entity.lua',
    'client/core/world/player_guard/effects/controls.lua',
    'client/core/world/player_guard/effects/interface.lua',
    'client/core/world/player_guard/state_policy.lua',
    'client/core/world/player_guard/policies/guest.lua',
    'client/core/world/player_guard/policies/authorization.lua',
    'client/core/world/player_guard/policies/spawn.lua',
    'client/core/world/player_guard.lua',
    'client/core/world/player_spawn.lua',
    'client/features/characters/preview.lua',
    'client/core/transport/request_bus.lua',
    'client/features/authorization/session_store.lua',
    'client/features/authorization/bootstrap.lua',
    'client/ui/state_bridge.lua',
    'client/ui/authorization_bridge.lua',
    'client/core/state/synchronizer.lua',
    'client/core/lifecycle/native_events.lua',
}
server_scripts {
	'server/core/runtime/resource_lifecycle.lua',
	'server/core/observability/logger.lua',
    'server/core/state/resource_store.lua',
    'server/core/state/resource_dispatcher.lua',
    'server/core/runtime/session_registry.lua',
    'server/core/runtime/authorization_attempt_registry.lua',
    'server/core/runtime/two_factor_authentication_challenge_registry.lua',
    'server/core/state/synchronizer.lua',
    'server/core/world/dimensions.lua',
    'server/core/world/player_world.lua',
    'server/core/security/player_state_guard.lua',
    'server/core/lifecycle/readiness.lua',
    'server/features/players/state_store.lua',
    'server/features/players/state_dispatcher.lua',
    'server/features/players/identifiers.lua',
    'server/features/players/session.lua',
    'server/features/players/spawn.lua',
    'server/features/authorization/completion.lua',
    'server/features/authorization/operation_registry.lua',
    'server/core/transport/request_dispatcher.lua',
    'server/features/authorization/session_middleware.lua',
    'server/features/authorization/request_handlers.lua',
    'server/features/characters/request_handlers.lua',
    'server/features/service_events/dispatcher.lua',
    'server/features/service_events/authorization_handlers.lua',
    'server/integrations/service/client.lua',
    'server/integrations/service/monitor.lua',
    'server/integrations/service/poller.lua',
    'server/core/lifecycle/native_events.lua',
    'server/bootstrap.lua'
}

-- ui-mode: dev
ui_page 'https://ui-dev.voliarp.com'

loadscreen 'ui/loading/index.html'
loadscreen_manual_shutdown 'yes'

files {
	'ui/index.html',
	'ui/assets/*',
	'ui/loading/*'
}
