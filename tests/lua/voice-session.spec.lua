local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
local screens, buckets, changes = {}, {}, {}
local nativeChannels = {}
local nextChannelId = 0
local joinCalls = 0
local creationFailure, joinFailure

env.Volia.Player.Chat = { Contract = { routing = { radius = 20 } } }
env.Volia.Player.Dimension = { StateKey = 'player:dimension' }
env.Volia.Player.State = {
	onChange = function(key, callback) changes[key] = callback end,
}
local screenChanged
env.Volia.UI = { Screens = {
	get = function(playerSource) return screens[playerSource] end,
	onChange = function(callback) screenChanged = callback end,
} }
env.GetPlayerRoutingBucket = function(playerSource) return buckets[playerSource] end
env.CreateVoiceChannel = function(mode, distance)
	assert(mode == 1 and distance == env.Volia.Player.Chat.Contract.routing.radius, 'Голос має бути просторовим із централізованою відстанню')
	if creationFailure then return 65535 end
	local id = nextChannelId
	nextChannelId = nextChannelId + 1
	nativeChannels[id] = { players = {} }
	return id
end
env.AddPlayerToVoiceChannel = function(channelId, playerSource)
	if joinFailure then error('Тестова помилка підключення') end
	joinCalls = joinCalls + 1
	assert(nativeChannels[channelId] ~= nil)
	nativeChannels[channelId].players[playerSource] = true
end
env.RemovePlayerFromVoiceChannel = function(channelId, playerSource)
	assert(nativeChannels[channelId] ~= nil)
	nativeChannels[channelId].players[playerSource] = nil
end
env.DeleteVoiceChannel = function(channelId)
	assert(nativeChannels[channelId] ~= nil, 'Канал не можна видаляти повторно')
	nativeChannels[channelId] = nil
end

local function channelForPlayer(playerSource)
	for id, channel in pairs(nativeChannels) do
		if channel.players[playerSource] then return id end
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

local secondChannel = channelForPlayer(2)
nativeChannels[secondChannel].players[2] = nil -- FiveM автоматично прибирає відключеного гравця.
runtime.players[2] = nil
runtime.emit('playerDropped', 2)
assert(nativeChannels[secondChannel] ~= nil and channelForPlayer(3) == secondChannel)
runtime.players[2] = 'Нова сесія'
update(2, 'game', 8)
assert(channelForPlayer(2) ~= secondChannel, 'Повторно використаний source не успадковує старий канал')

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
