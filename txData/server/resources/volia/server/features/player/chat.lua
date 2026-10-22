local source = assert(LoadResourceFile(GetCurrentResourceName(), 'shared/player/chat-message-types.json'), 'Missing chat types')
local definitions = json.decode(source)
Volia.Player.Chat = {types={}}
for _, definition in ipairs(definitions) do
	assert(type(definition.id)=='string' and not Volia.Player.Chat.types[definition.id], 'Invalid chat type')
	Volia.Player.Chat.types[definition.id] = definition
end

local config = Volia.UI.Contracts.chat
local State = Volia.Player.State
local Connection = Volia.ServiceClient.Server.PlayerConnection
local rates = {}
local sequence = 0
local epoch = tostring(os.time()) .. ':' .. tostring(GetGameTimer())
local function playing(player)
	local connection = Connection.get(player)
	local screen = Volia.UI.Screens.get(player)
	if not connection or not screen or screen.id ~= 'game' then return nil end
	local selected = State.getSelectedCharacterId(player)
	for _, character in ipairs(connection.characters) do
		if character.id == selected and tonumber(character.status)==2 then return character end
	end
end
Volia.UI.Requests.register('chat-send', function(player, data, done)
	local character = playing(player)
	if not character then return done({ok=false,error='Чат доступний після входу в гру.'}) end
	if not Volia.Player.Chat.types[data.type] or type(data.text)~='string' or #data.text>config.maximumLength*4 then
		return done({ok=false,error='Некоректне повідомлення чату.'})
	end
	local text = data.text:match('^%s*(.-)%s*$')
	local valid, length = pcall(utf8.len, text)
	if not valid or not length or length<1 or length>config.maximumLength or text:find('%c') then
		return done({ok=false,error='Повідомлення порожнє, задовге або містить недопустимі символи.'})
	end
	local ped=GetPlayerPed(player)
	if not ped or ped==0 or not DoesEntityExist(ped) then return done({ok=false,error='Персонаж ще не готовий до чату.'}) end
	local now=GetGameTimer()
	local rate=rates[player] or {tokens=config.burst,at=now}
	rate.tokens=math.min(config.burst,rate.tokens+math.max(0,now-rate.at)*config.messagesPerSecond/1000)
	rate.at=now
	rates[player]=rate
	if rate.tokens<1 then return done({ok=false,error='Повідомлення надходять надто часто. Зачекайте трохи.'}) end
	rate.tokens=rate.tokens-1
	sequence=sequence+1
	local message={id=epoch..':'..sequence,time=os.date('%H:%M:%S'),senderId=player,type=data.type,
		sender=character.firstName..' '..character.lastName,text=text}
	local origin=GetEntityCoords(ped)
	local bucket=GetPlayerRoutingBucket(player)
	for _, candidate in ipairs(GetPlayers()) do
		local recipient=tonumber(candidate)
		local target=recipient and GetPlayerPed(recipient) or 0
		if recipient and playing(recipient) and GetPlayerRoutingBucket(recipient)==bucket and target~=0 and DoesEntityExist(target) then
			local position=GetEntityCoords(target)
			local distance=(position.x-origin.x)^2+(position.y-origin.y)^2+(position.z-origin.z)^2
			if distance<=config.radius^2 then TriggerClientEvent(config.messageEvent,recipient,message) end
		end
	end
	done({ok=true})
end)
AddEventHandler('playerDropped',function() rates[source]=nil end)
