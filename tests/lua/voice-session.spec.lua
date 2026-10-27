local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
env.Volia.Cooldowns={try=function() return true end}
local screens, buckets, changes = {}, {}, {}
local nativeChannels = {}
local nextChannelId = 0
local joinCalls = 0
local creationFailure, joinFailure

env.Volia.Player.Chat = { Contract = { routing = { radius = 99 } } }
env.Volia.Player.Dimension = { StateKey = 'player:dimension' }
env.Volia.Player.State = {
	onChange = function(key, callback) changes[key] = callback end,
	getSelectedCharacterId = function(player) return 'character:' .. player end,
}
local screenChanged
env.Volia.UI = { Screens = {
	get = function(playerSource) return screens[playerSource] end,
	onChange = function(callback) screenChanged = callback end,
} }
env.GetPlayerRoutingBucket = function(playerSource) return buckets[playerSource] end
env.CreateVoiceChannel = function(mode, distance)
	assert(mode == 0 or (mode == 1 and distance == 20), 'Голос має власну конфігурацію відстані, незалежну від чату')
	if creationFailure then return 65535 end
	local id = nextChannelId
	nextChannelId = nextChannelId + 1
	nativeChannels[id] = { mode = mode, players = {} }
	return id
end
env.AddPlayerToVoiceChannel = function(channelId, playerSource)
	if joinFailure then error('Тестова помилка підключення') end
	joinCalls = joinCalls + 1
	assert(nativeChannels[channelId] ~= nil)
	nativeChannels[channelId].players[playerSource] = { muted = false, deaf = false }
end
env.SetPlayerMutedInVoiceChannel = function(channelId, player, muted)
	assert(nativeChannels[channelId].players[player])
	nativeChannels[channelId].players[player].muted = muted
end
env.SetPlayerDeafInVoiceChannel = function(channelId, player, deaf)
	assert(nativeChannels[channelId].players[player])
	nativeChannels[channelId].players[player].deaf = deaf
end
env.RemovePlayerFromVoiceChannel = function(channelId, playerSource)
	assert(nativeChannels[channelId] ~= nil)
	nativeChannels[channelId].players[playerSource] = nil
end
env.DeleteVoiceChannel = function(channelId)
	assert(nativeChannels[channelId] ~= nil, 'Канал не можна видаляти повторно')
	nativeChannels[channelId] = nil
end

local function channelForPlayer(playerSource, mode)
	for id, channel in pairs(nativeChannels) do
		if channel.mode == (mode or 1) and channel.players[playerSource] then return id end
	end
	return nil
end

local function update(playerSource, screen, bucket)
	screens[playerSource] = screen and { id = screen } or nil
	buckets[playerSource] = bucket
	screenChanged(playerSource)
	changes['player:dimension'](playerSource)
	runtime.advance(1)
end

runtime.players[1], runtime.players[2], runtime.players[3] = 'Перший', 'Другий', 'Третій'
screens[1], screens[2] = { id = 'game' }, { id = 'character-selection' }
buckets[1], buckets[2], buckets[3] = 0, 0, 7
runtime.load('shared/player/voice.lua')
runtime.load('server/core/voice/channels.lua')
runtime.load('server/core/voice/service.lua')
runtime.load('server/features/player/voice.lua')
runtime.emit('onResourceStart', 0, 'volia')
assert(channelForPlayer(1) == 0, 'Потрібно підтримувати нульовий ID каналу та вже присутніх гравців')
assert(channelForPlayer(2) == nil, 'На екрані вибору персонажа голос не підключається')

update(2, 'game', 0)
assert(channelForPlayer(2) == channelForPlayer(1), 'Гравці одного виміру мають ділити просторовий канал')
local previousJoins = joinCalls
update(2, 'game', 0)
assert(joinCalls == previousJoins, 'Повторний стан не має скидати налаштування учасника через повторне підключення')

update(2, 'game', 7)
update(3, 'game', 7)
assert(channelForPlayer(2) == channelForPlayer(3))
assert(channelForPlayer(2) ~= channelForPlayer(1), 'Голос різних вимірів має бути ізольований')
update(1, 'photo-studio', 15)
assert(channelForPlayer(1) == nil and nativeChannels[0] == nil, 'Вихід з гри прибирає учасника й порожній канал')

local Voice = env.Volia.Voice
local frequencies, transmitting = { [2] = '42', [3] = '42' }, {}
local unregisterRadio = Voice.registerRoute('radio.primary', {
	kind = 'radio', mode = 0, label = 'Рація',
	resolve = function(player)
		if frequencies[player] then return { key = frequencies[player], label = 'Канал ' .. frequencies[player], transmit = transmitting[player] == true } end
	end,
})
local radio = channelForPlayer(2, 0)
assert(radio ~= nil and radio == channelForPlayer(3, 0) and channelForPlayer(2) ~= nil,
	'Рація й просторовий голос мають незалежне одночасне членство')
assert(nativeChannels[radio].players[2].muted and not nativeChannels[radio].players[2].deaf,
	'Без PTT рація лише приймає звук')
local joinsBeforePtt = joinCalls
transmitting[2] = true
Voice.refresh(2)
assert(not nativeChannels[radio].players[2].muted and joinCalls == joinsBeforePtt, 'PTT не перепідключає учасника')
Voice.setRestriction(2, 'moderation:mute', { muted = true, label = 'Адміністративний мут' })
Voice.setRestriction(2, 'settings:microphone', { muted = true })
Voice.clearRestriction(2, 'settings:microphone')
assert(Voice.getState(2).muted and nativeChannels[radio].players[2].muted,
	'Зняття власного обмеження не скасовує адміністративний мут')
update(2, 'game', 8)
assert(nativeChannels[channelForPlayer(2)].players[2].muted and nativeChannels[radio].players[2].muted,
	'Мут діє після зміни виміру в усіх каналах')
Voice.setRestriction(2, 'radio:deaf', { scope = 'radio', deaf = true })
assert(nativeChannels[radio].players[2].deaf and not nativeChannels[channelForPlayer(2)].players[2].deaf)
update(2, 'photo-studio', 8)
assert(channelForPlayer(2) == nil and channelForPlayer(2, 0) == nil, 'Поза грою всі типи каналів відключаються')
update(2, 'game', 7)
radio = channelForPlayer(2, 0)
assert(nativeChannels[radio].players[2].muted and nativeChannels[radio].players[2].deaf,
	'Повернення в гру відновлює всі обмеження')
Voice.clearRestriction(2, 'radio:deaf')
Voice.clearRestriction(2, 'moderation:mute')
Voice.setRestriction(2, 'moderation:temporary', { muted = true, durationMs = 1000 })
Voice.setRestriction(2, 'moderation:temporary', { muted = true, durationMs = 2000 })
runtime.advance(1000)
assert(Voice.getState(2).muted, 'Старий таймер не знімає продовжений мут')
runtime.advance(1000)
assert(not Voice.getState(2).muted and not nativeChannels[radio].players[2].muted, 'Тимчасове обмеження завершується')
transmitting[2] = false
Voice.refresh(2)
Voice.setRestriction(2, 'radio:mute', { scope = 'radio', muted = true })
assert(not nativeChannels[channelForPlayer(2)].players[2].muted)
Voice.clearRestriction(2, 'radio:mute')
assert(nativeChannels[radio].players[2].muted, 'Зняття мута не вмикає передачу без PTT')
unregisterRadio()
assert(channelForPlayer(2, 0) == nil and channelForPlayer(2) ~= nil, 'Видалення маршруту не відключає інші канали')
Voice.setRestriction(2, 'session:temporary', { muted = true, durationMs = 5000 })

local secondChannel = channelForPlayer(2)
nativeChannels[secondChannel].players[2] = nil -- FiveM автоматично прибирає відключеного гравця.
runtime.players[2] = nil
runtime.emit('playerDropped', 2)
assert(nativeChannels[secondChannel] ~= nil and channelForPlayer(3) == secondChannel)
runtime.players[2] = 'Нова сесія'
update(2, 'game', 8)
assert(channelForPlayer(2) ~= secondChannel, 'Повторно використаний source не успадковує старий канал')
assert(not Voice.getState(2).muted, 'Нова сесія не успадковує обмеження старого source')

creationFailure = true
update(1, 'game', 9)
assert(channelForPlayer(1) == nil)
creationFailure = false
runtime.advance(2000)
assert(channelForPlayer(1) ~= nil, 'Створення каналу відновлюється без зміни екрана чи виміру')
update(1, 'photo-studio', 15)
joinFailure = true
local failedChannelId = nextChannelId
update(1, 'game', 9)
assert(channelForPlayer(1) == nil and nativeChannels[failedChannelId] == nil, 'Помилка підключення не лишає порожній канал')
joinFailure = false
runtime.advance(2000)
assert(channelForPlayer(1) ~= nil)

-- A new client voice connection must recover cached membership without losing restrictions.
Voice.setRestriction(2,'moderation:ready',{muted=true,deaf=true})
local beforeReady = joinCalls
local channelReady = channelForPlayer(2)
nativeChannels[channelReady].players[2]=nil
runtime.emit(env.Volia.Voice.Events.Request,2,{ready=true})
assert(joinCalls==beforeReady+1 and nativeChannels[channelReady].players[2].muted and nativeChannels[channelReady].players[2].deaf,
 'Client readiness restores membership and reapplies all server restrictions')
runtime.emit(env.Volia.Voice.Events.Request,2)
assert(joinCalls==beforeReady+1,'A normal snapshot request does not reconnect working voice')
joinFailure=true
Voice.resync(2,true)
joinFailure=false
runtime.advance(2000)
assert(joinCalls==beforeReady+2 and Voice.getState(2).connected,'Failed reconnects are retried even if a membership was cached')
Voice.clearRestriction(2,'moderation:ready')
buckets[2]=13
runtime.emit('onPlayerBucketChange',0,2)
runtime.advance(1)
assert(channelForPlayer(2)~=channelReady,'Native bucket changes reconcile voice without a replicated state write')

creationFailure = true
update(1, 'game', 10)
runtime.players[1] = nil
runtime.emit('playerDropped', 1)
runtime.players[1] = 'Повторно використаний source'
creationFailure = false
runtime.advance(2000)
assert(channelForPlayer(1) == nil, 'Відключення скасовує повторну спробу попередньої сесії')
creationFailure = true
update(1, 'game', 10)
creationFailure = false
changes['player:dimension'](1)
runtime.emit('onResourceStop', 0, 'інший-ресурс')
assert(next(nativeChannels) ~= nil)
runtime.emit('onResourceStop', 0, 'volia')
runtime.advance(3000)
assert(next(nativeChannels) == nil, 'Зупинка ресурсу прибирає всі канали та скасовує відкладені підключення')

print('Успішно: голосові сесії, просторові канали, ізоляція вимірів, повторне використання source і очищення ресурсу')
