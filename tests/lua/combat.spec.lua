local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
local screen = 'character-selection'
local ped = 10
local networkEnabled, lockonEnabled
local permissions = {}
local canAttack = true
env.Volia.World = { Zones = {canLocalAttack=function() return canAttack end} }
env.Volia.UI = { isScreenActive = function(id) return screen == id end }
env.PlayerId = function() return 5 end
env.PlayerPedId = function() return ped end
env.DoesEntityExist = function(entity) return entity ~= 0 end
env.NetworkSetFriendlyFireOption = function(enabled) networkEnabled = enabled end
env.SetPlayerLockon = function(player, enabled)
	assert(player == 5)
	lockonEnabled = enabled
end
env.SetCanAttackFriendly = function(entity, enabled, persistent)
	assert(persistent == false, 'Не можна встановлювати прапорець, який порушує прицілювання')
	permissions[entity] = enabled
end
runtime.load('client/features/player/combat.lua')
runtime.emit('onClientResourceStart', 0, 'volia')
assert(networkEnabled == false and lockonEnabled == false and permissions[10] == false)
screen = 'game'
runtime.emit('volia:ui:screen:applied', 0, { id = screen })
assert(networkEnabled and lockonEnabled and permissions[10])
canAttack = false
runtime.emit('volia:zones:local-changed', 0)
assert(networkEnabled == false and lockonEnabled == false and permissions[10] == false, 'Зелена зона забороняє бій')
canAttack = true
runtime.emit('volia:zones:local-changed', 0)
assert(networkEnabled and lockonEnabled and permissions[10], 'Вихід із зеленої зони відновлює бій')
runtime.emit('volia:player:character:loading', 0)
assert(networkEnabled == false and lockonEnabled == false)
ped = 20
runtime.emit('volia:player:character:spawned', 0)
assert(networkEnabled and lockonEnabled and permissions[20], 'Заміна персонажа має відновити бойову політику для нового ped')
screen = 'photo-studio'
runtime.emit('volia:ui:screen:applied', 0, { id = screen })
assert(networkEnabled == false and lockonEnabled == false and permissions[20] == false)
screen = 'game'
runtime.emit('volia:ui:screen:applied', 0, { id = screen })
runtime.emit('onClientResourceStop', 0, 'інший-ресурс')
assert(networkEnabled)
runtime.emit('onClientResourceStop', 0, 'volia')
assert(networkEnabled == false and lockonEnabled == false)
print('Успішно: бойова політика, захоплення цілі, заміна персонажа та ізоляція екранів')
