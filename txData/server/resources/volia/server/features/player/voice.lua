local Voice = Volia.Voice
local State = Volia.Player.State
local Screens = Volia.UI.Screens
local distance = tonumber(GetConvar('volia_voice_proximity_distance', tostring(Voice.Config.proximityDistance)))
if not distance or distance <= 0 or distance >= math.huge then
	Volia.Logger.error('Некоректна дальність голосу; використовується стандартне значення.')
	distance = Voice.Config.proximityDistance
end

Voice.registerRoute('proximity', {
	kind = 'proximity', mode = 1, distance = distance, label = 'Голос поруч',
	resolve = function(_, context)
		return { key = tostring(context.bucket) }
	end,
})

local function reconcile(player)
	if not player or GetPlayerName(player) == nil then return end
	local screen = Screens.get(player)
	Voice.setContext(player, {
		enabled = screen ~= nil and screen.id == 'game',
		bucket = GetPlayerRoutingBucket(player),
		characterId = State.getSelectedCharacterId(player),
	})
end

Screens.onChange(reconcile)
local function reconcileAfterState(player)
	SetTimeout(0, function() reconcile(player) end)
end
State.onChange(Volia.Player.Dimension.StateKey, reconcileAfterState)
State.onChange('player:selectedCharacterId', reconcileAfterState)
AddEventHandler('onResourceStart', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	for _, player in ipairs(GetPlayers()) do reconcile(tonumber(player)) end
end)

-- The client confirms gameplay readiness after its network session is available.
-- An initial channel assignment can precede the client's voice connection.
RegisterNetEvent(Voice.Events.Request, function(data)
	local player = source
	if not Volia.Cooldowns.try('voice:sync', 1000, player) then return end
	reconcile(player)
	Voice.resync(player, type(data)=='table' and data.ready==true)
end)
AddEventHandler('onPlayerBucketChange', function(player)
	reconcileAfterState(tonumber(player))
end)
