Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Identifiers = Volia.Player.Identifiers or {}
Volia.Player.Identifiers = Identifiers
local identifiersCache = {}

---@class VoliaPlayerIdentifierMap
---@field fivem string|nil
---@field license string|nil
---@field license2 string|nil
---@field discord string|nil
---@field ip string|nil

---@param playerSource number
---@return VoliaPlayerIdentifierMap
local function read(playerSource)
	local identifiers = {}

	for _, identifier in ipairs(GetPlayerIdentifiers(playerSource)) do
		local identifierType, identifierValue = identifier:match('^([^:]+):(.+)$')

		if identifierType ~= nil
			and identifierValue ~= nil
			and identifiers[identifierType] == nil then
			identifiers[identifierType] = identifierValue
		end
	end

	return identifiers
end

---@param playerSource number
---@return VoliaPlayerIdentifierMap
function Identifiers.read(playerSource)
	return read(playerSource)
end

---@param playerSource number
---@return VoliaPlayerIdentifierMap
function Identifiers.get(playerSource)
	local key = tostring(playerSource)
	local identifiers = identifiersCache[key]

	if identifiers == nil then
		identifiers = read(playerSource)
		identifiersCache[key] = identifiers
	end

	return identifiers
end

---@param playerSource number
---@return VoliaPlayerIdentifierMap
function Identifiers.refresh(playerSource)
	local identifiers = read(playerSource)
	identifiersCache[tostring(playerSource)] = identifiers

	return identifiers
end

---@param playerSource number
function Identifiers.clear(playerSource)
	identifiersCache[tostring(playerSource)] = nil
end

---@param identifiers VoliaPlayerIdentifierMap
---@return string|nil
function Identifiers.getLicense(identifiers)
	return identifiers.license2 or identifiers.license
end

---@param identifiers VoliaPlayerIdentifierMap
---@return string|nil
function Identifiers.getIp(identifiers)
	local ip = identifiers.ip
	if ip == nil then
		return nil
	end

	local bracketedIp = ip:match('^%[([^%]]+)%]:%d+$')
	if bracketedIp ~= nil then
		return bracketedIp
	end

	return ip:match('^([^:]+):%d+$') or ip
end

AddEventHandler('playerDropped', function()
	Identifiers.clear(source)
end)
