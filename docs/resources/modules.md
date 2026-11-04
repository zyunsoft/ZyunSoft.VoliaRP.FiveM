# Покажчик власних модулів

[Архітектура](README.md) · [API ядра](core.md) · [Межі фіч](features.md)

Склад на 02.11.2026. Перелік охоплює власні `.lua`/`.js` файли, крім зібраних NUI assets.
Позначення шару описує роль, а не підтвердження виконання кожної гілки в GTA.
Порядок запуску дивитися в маніфестах, а не в алфавітному порядку цього покажчика.


## volia


### client/core

- [client/core/animations/poses.lua](../../txData/server/resources/volia/client/core/animations/poses.lua)

- [client/core/animations/service.lua](../../txData/server/resources/volia/client/core/animations/service.lua)

- [client/core/context-menu/registry.lua](../../txData/server/resources/volia/client/core/context-menu/registry.lua)

- [client/core/cooldowns.lua](../../txData/server/resources/volia/client/core/cooldowns.lua)

- [client/core/diagnostics/catalogs.lua](../../txData/server/resources/volia/client/core/diagnostics/catalogs.lua)

- [client/core/minigames/service.lua](../../txData/server/resources/volia/client/core/minigames/service.lua)
- [client/core/minigames/timed-action.lua](../../txData/server/resources/volia/client/core/minigames/timed-action.lua)

- [client/core/player/character-session.lua](../../txData/server/resources/volia/client/core/player/character-session.lua)

- [client/core/player/protection.lua](../../txData/server/resources/volia/client/core/player/protection.lua)

- [client/core/player/state.lua](../../txData/server/resources/volia/client/core/player/state.lua)

- [client/core/presentation/portrait.lua](../../txData/server/resources/volia/client/core/presentation/portrait.lua)

- [client/core/presentation/preview.lua](../../txData/server/resources/volia/client/core/presentation/preview.lua)

- [client/core/reticles/registry.lua](../../txData/server/resources/volia/client/core/reticles/registry.lua)

- [client/core/targeting/registry.lua](../../txData/server/resources/volia/client/core/targeting/registry.lua)

- [client/core/ui/action-feedback.lua](../../txData/server/resources/volia/client/core/ui/action-feedback.lua)

- [client/core/ui/confirmation-requests.lua](../../txData/server/resources/volia/client/core/ui/confirmation-requests.lua)

- [client/core/ui/control-labels.lua](../../txData/server/resources/volia/client/core/ui/control-labels.lua)

- [client/core/ui/key-bindings.lua](../../txData/server/resources/volia/client/core/ui/key-bindings.lua)

- [client/core/ui/page-scope.lua](../../txData/server/resources/volia/client/core/ui/page-scope.lua)

- [client/core/ui/screens.lua](../../txData/server/resources/volia/client/core/ui/screens.lua)

- [client/core/ui/transport.lua](../../txData/server/resources/volia/client/core/ui/transport.lua)


### client/features

- [client/features/admin/operator.lua](../../txData/server/resources/volia/client/features/admin/operator.lua)

- [client/features/admin/photo-studio.lua](../../txData/server/resources/volia/client/features/admin/photo-studio.lua)

- [client/features/context-menu/personal.lua](../../txData/server/resources/volia/client/features/context-menu/personal.lua)

- [client/features/context-menu/targets.lua](../../txData/server/resources/volia/client/features/context-menu/targets.lua)

- [client/features/injuries/interactions.lua](../../txData/server/resources/volia/client/features/injuries/interactions.lua)

- [client/features/injuries/state.lua](../../txData/server/resources/volia/client/features/injuries/state.lua)

- [client/features/minigames/button-mash.lua](../../txData/server/resources/volia/client/features/minigames/button-mash.lua)

- [client/features/player/appearance-diagnostics.lua](../../txData/server/resources/volia/client/features/player/appearance-diagnostics.lua)

- [client/features/player/appearance-inspection.lua](../../txData/server/resources/volia/client/features/player/appearance-inspection.lua)

- [client/features/player/appearance.lua](../../txData/server/resources/volia/client/features/player/appearance.lua)

- [client/features/player/catalog-export.lua](../../txData/server/resources/volia/client/features/player/catalog-export.lua)

- [client/features/player/character-appearance.lua](../../txData/server/resources/volia/client/features/player/character-appearance.lua)

- [client/features/player/character-creation.lua](../../txData/server/resources/volia/client/features/player/character-creation.lua)

- [client/features/player/character-selection.lua](../../txData/server/resources/volia/client/features/player/character-selection.lua)

- [client/features/player/chat.lua](../../txData/server/resources/volia/client/features/player/chat.lua)

- [client/features/player/clothing/catalog.lua](../../txData/server/resources/volia/client/features/player/clothing/catalog.lua)

- [client/features/player/clothing.lua](../../txData/server/resources/volia/client/features/player/clothing.lua)

- [client/features/player/combat.lua](../../txData/server/resources/volia/client/features/player/combat.lua)

- [client/features/player/compass.lua](../../txData/server/resources/volia/client/features/player/compass.lua)

- [client/features/player/ground-kick.lua](../../txData/server/resources/volia/client/features/player/ground-kick.lua)

- [client/features/player/inventory.lua](../../txData/server/resources/volia/client/features/player/inventory.lua)

- [client/features/player/hud.lua](../../txData/server/resources/volia/client/features/player/hud.lua)

- [client/features/player/pointing.lua](../../txData/server/resources/volia/client/features/player/pointing.lua)

- [client/features/player/spawn-surface.lua](../../txData/server/resources/volia/client/features/player/spawn-surface.lua)

- [client/features/player/spawn.lua](../../txData/server/resources/volia/client/features/player/spawn.lua)

- [client/features/player/sprint-policy.lua](../../txData/server/resources/volia/client/features/player/sprint-policy.lua)

- [client/features/player/stance.lua](../../txData/server/resources/volia/client/features/player/stance.lua)

- [client/features/player/user-settings.lua](../../txData/server/resources/volia/client/features/player/user-settings.lua)

- [client/features/player/voice-status.lua](../../txData/server/resources/volia/client/features/player/voice-status.lua)

- [client/features/reticles/controller.lua](../../txData/server/resources/volia/client/features/reticles/controller.lua)

- [client/features/reticles/interaction.lua](../../txData/server/resources/volia/client/features/reticles/interaction.lua)

- [client/features/synchronization/air-alert.lua](../../txData/server/resources/volia/client/features/synchronization/air-alert.lua)

- [client/features/synchronization/time.lua](../../txData/server/resources/volia/client/features/synchronization/time.lua)

- [client/features/synchronization/weather.lua](../../txData/server/resources/volia/client/features/synchronization/weather.lua)

- [client/features/targeting/providers.lua](../../txData/server/resources/volia/client/features/targeting/providers.lua)

- [client/features/targeting/scanner.lua](../../txData/server/resources/volia/client/features/targeting/scanner.lua)

- [client/features/vehicle/engine.lua](../../txData/server/resources/volia/client/features/vehicle/engine.lua)

- [client/features/vehicle/entry.lua](../../txData/server/resources/volia/client/features/vehicle/entry.lua)

- [client/features/vehicle/hud-state.lua](../../txData/server/resources/volia/client/features/vehicle/hud-state.lua)

- [client/features/vehicle/hud.lua](../../txData/server/resources/volia/client/features/vehicle/hud.lua)

- [client/features/vehicle/impact.lua](../../txData/server/resources/volia/client/features/vehicle/impact.lua)

- [client/features/vehicle/locks.lua](../../txData/server/resources/volia/client/features/vehicle/locks.lua)

- [client/features/vehicle/maneuvers.lua](../../txData/server/resources/volia/client/features/vehicle/maneuvers.lua)

- [client/features/vehicle/placement.lua](../../txData/server/resources/volia/client/features/vehicle/placement.lua)

- [client/features/vehicle/presentation.lua](../../txData/server/resources/volia/client/features/vehicle/presentation.lua)

- [client/features/vehicle/push-physics.lua](../../txData/server/resources/volia/client/features/vehicle/push-physics.lua)

- [client/features/vehicle/seat-transfers.lua](../../txData/server/resources/volia/client/features/vehicle/seat-transfers.lua)

- [client/features/vehicle/seatbelt.lua](../../txData/server/resources/volia/client/features/vehicle/seatbelt.lua)

- [client/features/vehicle/seats.lua](../../txData/server/resources/volia/client/features/vehicle/seats.lua)

- [client/features/zones/address.lua](../../txData/server/resources/volia/client/features/zones/address.lua)

- [client/features/zones/debug.lua](../../txData/server/resources/volia/client/features/zones/debug.lua)

- [client/features/zones/ghost.lua](../../txData/server/resources/volia/client/features/zones/ghost.lua)

- [client/features/zones/state.lua](../../txData/server/resources/volia/client/features/zones/state.lua)


### resource

- [fxmanifest.lua](../../txData/server/resources/volia/fxmanifest.lua)


### server/core

- [server/core/auth/totp.js](../../txData/server/resources/volia/server/core/auth/totp.js)

- [server/core/auth/two-factor-crypto.js](../../txData/server/resources/volia/server/core/auth/two-factor-crypto.js)

- [server/core/cooldowns.lua](../../txData/server/resources/volia/server/core/cooldowns.lua)

- [server/core/player/character-appearance.lua](../../txData/server/resources/volia/server/core/player/character-appearance.lua)

- [server/core/player/action-feedback.lua](../../txData/server/resources/volia/server/core/player/action-feedback.lua)

- [server/core/player/character-visual-state.lua](../../txData/server/resources/volia/server/core/player/character-visual-state.lua)

- [server/core/player/dimension.lua](../../txData/server/resources/volia/server/core/player/dimension.lua)

- [server/core/player/identity.lua](../../txData/server/resources/volia/server/core/player/identity.lua)

- [server/core/player/ownership.lua](../../txData/server/resources/volia/server/core/player/ownership.lua)

- [server/core/player/spawn-position.lua](../../txData/server/resources/volia/server/core/player/spawn-position.lua)

- [server/core/player/spawn.lua](../../txData/server/resources/volia/server/core/player/spawn.lua)

- [server/core/player/state.lua](../../txData/server/resources/volia/server/core/player/state.lua)

- [server/core/service/client.lua](../../txData/server/resources/volia/server/core/service/client.lua)

- [server/core/service/config.lua](../../txData/server/resources/volia/server/core/service/config.lua)

- [server/core/service/errors.lua](../../txData/server/resources/volia/server/core/service/errors.lua)

- [server/core/service/events/api/acknowledge.lua](../../txData/server/resources/volia/server/core/service/events/api/acknowledge.lua)

- [server/core/service/events/api/poll.lua](../../txData/server/resources/volia/server/core/service/events/api/poll.lua)

- [server/core/service/events/registry.lua](../../txData/server/resources/volia/server/core/service/events/registry.lua)

- [server/core/service/events/runner.lua](../../txData/server/resources/volia/server/core/service/events/runner.lua)

- [server/core/service/init.lua](../../txData/server/resources/volia/server/core/service/init.lua)

- [server/core/service/middlewares/common/rate-limit.lua](../../txData/server/resources/volia/server/core/service/middlewares/common/rate-limit.lua)

- [server/core/service/middlewares/common/service-auth.lua](../../txData/server/resources/volia/server/core/service/middlewares/common/service-auth.lua)

- [server/core/service/middlewares/server/chain.lua](../../txData/server/resources/volia/server/core/service/middlewares/server/chain.lua)

- [server/core/service/middlewares/user/chain.lua](../../txData/server/resources/volia/server/core/service/middlewares/user/chain.lua)

- [server/core/service/middlewares/user/character/chain.lua](../../txData/server/resources/volia/server/core/service/middlewares/user/character/chain.lua)

- [server/core/service/middlewares/user/character/identity.lua](../../txData/server/resources/volia/server/core/service/middlewares/user/character/identity.lua)

- [server/core/service/middlewares/user/identity.lua](../../txData/server/resources/volia/server/core/service/middlewares/user/identity.lua)

- [server/core/service/outbox.lua](../../txData/server/resources/volia/server/core/service/outbox.lua)

- [server/core/service/pipeline.lua](../../txData/server/resources/volia/server/core/service/pipeline.lua)

- [server/core/service/response.lua](../../txData/server/resources/volia/server/core/service/response.lua)

- [server/core/service/synchronization.lua](../../txData/server/resources/volia/server/core/service/synchronization.lua)

- [server/core/ui/confirmation-requests.lua](../../txData/server/resources/volia/server/core/ui/confirmation-requests.lua)

- [server/core/ui/request-fingerprint.js](../../txData/server/resources/volia/server/core/ui/request-fingerprint.js)

- [server/core/ui/requests.lua](../../txData/server/resources/volia/server/core/ui/requests.lua)

- [server/core/ui/screens.lua](../../txData/server/resources/volia/server/core/ui/screens.lua)

- [server/core/voice/channels.lua](../../txData/server/resources/volia/server/core/voice/channels.lua)

- [server/core/voice/service.lua](../../txData/server/resources/volia/server/core/voice/service.lua)

- [server/core/world/online-count.lua](../../txData/server/resources/volia/server/core/world/online-count.lua)


### server/features

- [server/features/admin/catalog-export.lua](../../txData/server/resources/volia/server/features/admin/catalog-export.lua)

- [server/features/admin/character-recreation.lua](../../txData/server/resources/volia/server/features/admin/character-recreation.lua)

- [server/features/admin/operator.lua](../../txData/server/resources/volia/server/features/admin/operator.lua)

- [server/features/admin/photo-studio-capture-storage.js](../../txData/server/resources/volia/server/features/admin/photo-studio-capture-storage.js)

- [server/features/admin/photo-studio.lua](../../txData/server/resources/volia/server/features/admin/photo-studio.lua)

- [server/features/injuries/damage.lua](../../txData/server/resources/volia/server/features/injuries/damage.lua)

- [server/features/injuries/history.lua](../../txData/server/resources/volia/server/features/injuries/history.lua)

- [server/features/injuries/interactions.lua](../../txData/server/resources/volia/server/features/injuries/interactions.lua)

- [server/features/injuries/sources.lua](../../txData/server/resources/volia/server/features/injuries/sources.lua)

- [server/features/injuries/state.lua](../../txData/server/resources/volia/server/features/injuries/state.lua)

- [server/features/player/character-creation-persistence.lua](../../txData/server/resources/volia/server/features/player/character-creation-persistence.lua)

- [server/features/player/character-selection.lua](../../txData/server/resources/volia/server/features/player/character-selection.lua)

- [server/features/player/chat-acquaintance-resolver.lua](../../txData/server/resources/volia/server/features/player/chat-acquaintance-resolver.lua)

- [server/features/player/chat.lua](../../txData/server/resources/volia/server/features/player/chat.lua)

- [server/features/player/connection.lua](../../txData/server/resources/volia/server/features/player/connection.lua)

- [server/features/player/ground-kick.lua](../../txData/server/resources/volia/server/features/player/ground-kick.lua)

- [server/features/player/inventory.lua](../../txData/server/resources/volia/server/features/player/inventory.lua)

- [server/features/player/session.lua](../../txData/server/resources/volia/server/features/player/session.lua)

- [server/features/player/two-factor.lua](../../txData/server/resources/volia/server/features/player/two-factor.lua)

- [server/features/player/user-settings.lua](../../txData/server/resources/volia/server/features/player/user-settings.lua)

- [server/features/player/voice.lua](../../txData/server/resources/volia/server/features/player/voice.lua)

- [server/features/synchronization/air-alert.lua](../../txData/server/resources/volia/server/features/synchronization/air-alert.lua)

- [server/features/synchronization/characters.lua](../../txData/server/resources/volia/server/features/synchronization/characters.lua)

- [server/features/synchronization/forecast.lua](../../txData/server/resources/volia/server/features/synchronization/forecast.lua)

- [server/features/synchronization/time.lua](../../txData/server/resources/volia/server/features/synchronization/time.lua)

- [server/features/synchronization/weather.lua](../../txData/server/resources/volia/server/features/synchronization/weather.lua)

- [server/features/vehicle/chat.lua](../../txData/server/resources/volia/server/features/vehicle/chat.lua)

- [server/features/vehicle/engine.lua](../../txData/server/resources/volia/server/features/vehicle/engine.lua)

- [server/features/vehicle/entry.lua](../../txData/server/resources/volia/server/features/vehicle/entry.lua)

- [server/features/vehicle/locks.lua](../../txData/server/resources/volia/server/features/vehicle/locks.lua)

- [server/features/vehicle/maneuvers.lua](../../txData/server/resources/volia/server/features/vehicle/maneuvers.lua)

- [server/features/vehicle/policies.lua](../../txData/server/resources/volia/server/features/vehicle/policies.lua)

- [server/features/vehicle/provider.lua](../../txData/server/resources/volia/server/features/vehicle/provider.lua)

- [server/features/vehicle/seat-transfers.lua](../../txData/server/resources/volia/server/features/vehicle/seat-transfers.lua)

- [server/features/vehicle/seatbelt.lua](../../txData/server/resources/volia/server/features/vehicle/seatbelt.lua)

- [server/features/zones/damage.lua](../../txData/server/resources/volia/server/features/zones/damage.lua)

- [server/features/zones/notices.lua](../../txData/server/resources/volia/server/features/zones/notices.lua)

- [server/features/zones/provider.lua](../../txData/server/resources/volia/server/features/zones/provider.lua)

- [server/features/zones/state.lua](../../txData/server/resources/volia/server/features/zones/state.lua)


### shared/core

- [shared/core/clock.lua](../../txData/server/resources/volia/shared/core/clock.lua)

- [shared/core/cooldowns.lua](../../txData/server/resources/volia/shared/core/cooldowns.lua)

- [shared/core/logger.lua](../../txData/server/resources/volia/shared/core/logger.lua)


### shared/player

- [shared/player/actions.lua](../../txData/server/resources/volia/shared/player/actions.lua)

- [shared/player/character.lua](../../txData/server/resources/volia/shared/player/character.lua)

- [shared/player/chat-contract.lua](../../txData/server/resources/volia/shared/player/chat-contract.lua)

- [shared/player/combat.lua](../../txData/server/resources/volia/shared/player/combat.lua)

- [shared/player/damage-history.lua](../../txData/server/resources/volia/shared/player/damage-history.lua)

- [shared/player/damage-sources.lua](../../txData/server/resources/volia/shared/player/damage-sources.lua)

- [shared/player/dimension.lua](../../txData/server/resources/volia/shared/player/dimension.lua)

- [shared/player/injuries.lua](../../txData/server/resources/volia/shared/player/injuries.lua)

- [shared/player/settings.lua](../../txData/server/resources/volia/shared/player/settings.lua)

- [shared/player/targeting.lua](../../txData/server/resources/volia/shared/player/targeting.lua)

- [shared/player/vehicle-presentation.lua](../../txData/server/resources/volia/shared/player/vehicle-presentation.lua)

- [shared/player/vehicle.lua](../../txData/server/resources/volia/shared/player/vehicle.lua)

- [shared/player/voice.lua](../../txData/server/resources/volia/shared/player/voice.lua)


### shared/ui

- [shared/ui/contracts.lua](../../txData/server/resources/volia/shared/ui/contracts.lua)


### shared/world

- [shared/world/address-labels.lua](../../txData/server/resources/volia/shared/world/address-labels.lua)

- [shared/world/air-alert.lua](../../txData/server/resources/volia/shared/world/air-alert.lua)

- [shared/world/online-count.lua](../../txData/server/resources/volia/shared/world/online-count.lua)

- [shared/world/time.lua](../../txData/server/resources/volia/shared/world/time.lua)

- [shared/world/water-surfaces.lua](../../txData/server/resources/volia/shared/world/water-surfaces.lua)

- [shared/world/weather.lua](../../txData/server/resources/volia/shared/world/weather.lua)

- [shared/world/zones.lua](../../txData/server/resources/volia/shared/world/zones.lua)


## volia-assets


### client/core

- [client/core/map.lua](../../txData/server/resources/volia-assets/client/core/map.lua)


### client/features

- [client/features/interface/branding.lua](../../txData/server/resources/volia-assets/client/features/interface/branding.lua)

- [client/features/interface/controls.lua](../../txData/server/resources/volia-assets/client/features/interface/controls.lua)

- [client/features/interface/idle-camera.lua](../../txData/server/resources/volia-assets/client/features/interface/idle-camera.lua)

- [client/features/world/map/aircraft-carrier-zancudo.lua](../../txData/server/resources/volia-assets/client/features/world/map/aircraft-carrier-zancudo.lua)

- [client/features/world/map/aircraft-carrier.lua](../../txData/server/resources/volia-assets/client/features/world/map/aircraft-carrier.lua)

- [client/features/world/map/cargo-ship.lua](../../txData/server/resources/volia-assets/client/features/world/map/cargo-ship.lua)

- [client/features/world/map/casino-roof.lua](../../txData/server/resources/volia-assets/client/features/world/map/casino-roof.lua)

- [client/features/world/map/cayo-perico.lua](../../txData/server/resources/volia-assets/client/features/world/map/cayo-perico.lua)

- [client/features/world/map/elysian-island-freighter.lua](../../txData/server/resources/volia-assets/client/features/world/map/elysian-island-freighter.lua)

- [client/features/world/map/elysian-island-port.lua](../../txData/server/resources/volia-assets/client/features/world/map/elysian-island-port.lua)

- [client/features/world/map/heist-yacht.lua](../../txData/server/resources/volia-assets/client/features/world/map/heist-yacht.lua)

- [client/features/world/map/kortz-center.lua](../../txData/server/resources/volia-assets/client/features/world/map/kortz-center.lua)

- [client/features/world/map/los-santos.lua](../../txData/server/resources/volia-assets/client/features/world/map/los-santos.lua)

- [client/features/world/map/paleto-bay-yacht.lua](../../txData/server/resources/volia-assets/client/features/world/map/paleto-bay-yacht.lua)

- [client/features/world/map/palmer-taylor-power-station.lua](../../txData/server/resources/volia-assets/client/features/world/map/palmer-taylor-power-station.lua)

- [client/features/world/map/port-cargo-ship.lua](../../txData/server/resources/volia-assets/client/features/world/map/port-cargo-ship.lua)

- [client/features/world/map/port-turquoise-ship.lua](../../txData/server/resources/volia-assets/client/features/world/map/port-turquoise-ship.lua)

- [client/features/world/map/prison.lua](../../txData/server/resources/volia-assets/client/features/world/map/prison.lua)

- [client/features/world/map/terminal-boat.lua](../../txData/server/resources/volia-assets/client/features/world/map/terminal-boat.lua)

- [client/features/world/map/terminal-container-ship.lua](../../txData/server/resources/volia-assets/client/features/world/map/terminal-container-ship.lua)


### resource

- [fxmanifest.lua](../../txData/server/resources/volia-assets/fxmanifest.lua)


## volia-loadscreen


### resource

- [fxmanifest.lua](../../txData/server/resources/volia-loadscreen/fxmanifest.lua)

- [loading.js](../../txData/server/resources/volia-loadscreen/loading.js)

## Vehicle speed limits

- [client/core/vehicle/speed-limits.lua](../../txData/server/resources/volia/client/core/vehicle/speed-limits.lua) — єдине застосування максимуму швидкості, об’єднання правил, власник фізики та очищення.
- [shared/player/vehicle-tyres.lua](../../txData/server/resources/volia/shared/player/vehicle-tyres.lua) — формула частки пробитих коліс і нижня межа 15 км/год.
- [client/features/vehicle/tyres.lua](../../txData/server/resources/volia/client/features/vehicle/tyres.lua) — стан шин як правило спільного регулятора.
- [shared/player/vehicle-offroad.lua](../../txData/server/resources/volia/shared/player/vehicle-offroad.lua) — матеріали поверхонь, профілі прохідності й баланс максимуму швидкості.
- [client/features/vehicle/offroad.lua](../../txData/server/resources/volia/client/features/vehicle/offroad.lua) — матеріали коліс із контактом і правило бездоріжжя для спільного регулятора.
