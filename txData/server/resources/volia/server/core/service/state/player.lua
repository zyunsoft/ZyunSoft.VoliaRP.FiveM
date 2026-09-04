local State = Volia.ServiceClient.Server.State
local Cache = State.Cache
local PlayerIdentifiers = Volia.PlayerIdentifiers
local playerLicenses = {}
local pendingPlayerSessions = {}
local playerSessions = {}

local function getLicense(source)
	local identifiers = PlayerIdentifiers.get(source)
	return PlayerIdentifiers.getLicense(identifiers)
end

local function bind(source)
	local license = getLicense(source)

	if license ~= nil then
		playerLicenses[tostring(source)] = license
	end

	return license
end

---@class PlayerStateContext
---@field source number
---@field identifier string|nil
---@field server StateSnapshot|nil
---@field userId string|nil
---@field characterId string|nil
---@field user StateSnapshot|nil
---@field character StateSnapshot|nil

---@param source number
---@return string|nil
function State.getPlayerIdentifier(source)
	local key = tostring(source)
	return playerLicenses[key] or bind(source)
end

---@param source number
---@param userId string|number
---@param characterId string|number|nil
function State.bindPlayer(source, userId, characterId)
	playerSessions[tostring(source)] = {
		userId = tostring(userId),
		characterId = characterId and tostring(characterId) or nil,
	}
end

---@param source number
---@param userId string|number
---@param characterId string|number|nil
function State.preparePlayer(source, userId, characterId)
	pendingPlayerSessions[tostring(source)] = {
		userId = tostring(userId),
		characterId = characterId and tostring(characterId) or nil,
	}
end

---@param source number
---@param oldSource string|number|nil
---@return boolean
function State.promotePlayer(source, oldSource)
	local pendingKey = tostring(oldSource or source)
	local pendingSession = pendingPlayerSessions[pendingKey]

	if pendingSession == nil then
		return false
	end

	playerSessions[tostring(source)] = pendingSession
	pendingPlayerSessions[pendingKey] = nil

	return true
end

---@param source number
---@return string|nil
function State.getPlayerUserId(source)
	local session = playerSessions[tostring(source)]

	return session and session.userId or nil
end

---@param source number
---@param characterId string|number|nil
function State.setPlayerCharacter(source, characterId)
	local session = playerSessions[tostring(source)]

	if session == nil then
		return
	end

	session.characterId = characterId and tostring(characterId) or nil
end

---@param source number
---@return PlayerStateContext
function State.getPlayerContext(source)
	local session = playerSessions[tostring(source)] or {}
	local user = session.userId and State.getUser(session.userId) or nil
	local character = session.characterId and State.getCharacter(session.characterId) or nil

	return {
		source = source,
		identifier = State.getPlayerIdentifier(source),
		server = State.getServer(),
		userId = session.userId,
		characterId = session.characterId,
		user = user,
		character = character,
	}
end

---@param source number
---@return StateSnapshot|nil
function State.getPlayerUser(source)
	local userId = State.getPlayerUserId(source)

	return userId and State.getUser(userId) or nil
end

---@param source number
---@return StateSnapshot|nil
function State.getPlayerCharacter(source)
	local session = playerSessions[tostring(source)]

	if session == nil or session.characterId == nil then
		return nil
	end

	return State.getCharacter(session.characterId)
end

---@param source number
function State.clearPlayer(source)
	local key = tostring(source)
	local session = playerSessions[key] or pendingPlayerSessions[key]

	if session ~= nil then
		Cache.remove('user', session.userId)

		if session.characterId ~= nil then
			Cache.remove('character', session.characterId)
		end
	end

	playerSessions[key] = nil
	pendingPlayerSessions[key] = nil
	playerLicenses[key] = nil
end

local currentResourceName = GetCurrentResourceName()

AddEventHandler('playerJoining', function()
	bind(source)
end)

AddEventHandler('playerDropped', function()
	State.clearPlayer(source)
end)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= currentResourceName then
		return
	end

	for _, playerSource in ipairs(GetPlayers()) do
		bind(playerSource)
	end
end)
