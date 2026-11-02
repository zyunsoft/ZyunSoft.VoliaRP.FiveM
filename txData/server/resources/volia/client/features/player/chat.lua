local contract = Volia.Player.Chat.Contract
local Chat = Volia.Player.Chat
local currentCharacterId
local currentServerSessionId

local function normalizeMessageMetadata(message)
	if type(message)=='table' and type(message.metadata)=='table' and next(message.metadata)==nil
		and type(json.object)=='function' then message.metadata=json.object() end
end
Volia.UI.callback('chat-send', function(data, done, metadata)
	Volia.UI.requestServer('chat-send', data, function(result)
		if type(result)=='table' and result.ok then normalizeMessageMetadata(result.message) end
		done(result)
	end, metadata)
end)
Volia.UI.serverCallback('chat-context')
Volia.UI.serverCallback('chat-rollback')

local function validIdentifier(value, maximumLength, allowColon)
	if type(value) ~= 'string' or #value < 1 or #value > maximumLength then return false end
	local pattern = allowColon and '^[%w:_%-]+$' or '^[%w_%-]+$'
	return value:match(pattern) ~= nil
end

local function updateContext(characterId, serverSessionId, author)
	if type(serverSessionId) ~= 'string' or serverSessionId == '' or #serverSessionId > 96 then return end
	if characterId == '' then characterId = nil end
	if characterId ~= nil and (type(characterId) ~= 'string' or characterId == '' or #characterId > 64) then return end
	currentCharacterId = characterId
	currentServerSessionId = serverSessionId
	Volia.UI.send({
		type = 'chat:context',
		payload = { characterId = characterId, serverSessionId = serverSessionId, author = author },
	})
end

RegisterNetEvent(contract.serverSession.event, function(characterId, serverSessionId, author)
	if source ~= 65535 then return end
	updateContext(characterId, serverSessionId, author)
end)

RegisterNetEvent(contract.messageEvent, function(envelope)
	if source ~= 65535 then return end
	local message = type(envelope) == 'table' and envelope.message or nil
	local author = type(message) == 'table' and message.author or nil
	local definition = type(message) == 'table' and type(message.type) == 'string' and Chat.types[message.type] or nil
	if
		type(envelope) ~= 'table'
		or not Chat.hasOnlyModelFields(envelope, 'recipientEnvelope')
		or not Chat.hasRequiredModelFields(envelope, 'recipientEnvelope')
		or type(envelope.recipientCharacterId) ~= 'string'
		or envelope.recipientCharacterId ~= currentCharacterId
		or envelope.serverSessionId ~= currentServerSessionId
		or not Chat.hasOnlyModelFields(message, 'recipientMessage')
		or not Chat.hasRequiredModelFields(message, 'recipientMessage')
		or not Chat.hasOnlyModelFields(author, 'recipientAuthorSignature')
		or not Chat.hasRequiredModelFields(author, 'recipientAuthorSignature')
		or not definition
		or type(message.messageId) ~= 'string' or #message.messageId > 96 or not message.messageId:match('^[%w:_%-]+$')
		or type(message.sequence) ~= 'number' or message.sequence < 0 or message.sequence % 1 ~= 0
		or type(message.serverTime) ~= 'string' or not message.serverTime:match('^%d%d:%d%d:%d%d$')
		or type(message.text) ~= 'string'
		or (message.serverRoleplay ~= nil and message.serverRoleplay ~= true)
		or type(message.canRollback) ~= 'boolean'
		or type(message.rollbackRemainingMs) ~= 'number' or message.rollbackRemainingMs < 0
		or message.rollbackRemainingMs > contract.rollback.windowSeconds * 1000
		or message.rollbackRemainingMs % 1 ~= 0
		or (message.rollbackStatus ~= 'active' and message.rollbackStatus ~= contract.rollback.status)
		or type(author.playerId) ~= 'number' or author.playerId < 0 or author.playerId % 1 ~= 0
		or type(author.displayName) ~= 'string' or #author.displayName < 1 or #author.displayName > 96
		or type(message.metadata) ~= 'table' or not Chat.hasValidMetadata(message.type, message.metadata)
	then
		return
	end
	normalizeMessageMetadata(message)
	Volia.UI.send({ type = 'chat:message', payload = envelope })
end)

RegisterNetEvent(contract.rollback.event, function(payload)
	if source ~= 65535 then return end
	if type(payload) ~= 'table'
		or not Chat.hasOnlyModelFields(payload, 'rollbackEvent')
		or not Chat.hasRequiredModelFields(payload, 'rollbackEvent')
		or not validIdentifier(payload.messageId, 96, true)
		or payload.status ~= contract.rollback.status
		or type(payload.rolledBackAt) ~= 'number' or payload.rolledBackAt < 0
		or payload.serverSessionId ~= currentServerSessionId
	then
		return
	end
	Volia.UI.send({ type = 'chat:message-rolled-back', payload = payload })
end)

AddEventHandler('volia:ui:ready', function()
	Volia.UI.requestServer('chat-context', {}, function(result)
		if type(result) == 'table' and result.ok then updateContext(result.characterId, result.serverSessionId, result.author) end
	end)
end)
