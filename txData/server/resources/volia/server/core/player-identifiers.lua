Volia = Volia or {}
Volia.PlayerIdentifiers = Volia.PlayerIdentifiers or {}
local identifiersCache = {}

---@class VoliaPlayerIdentifierMap
---@field [string] string

---@param source number
---@return VoliaPlayerIdentifierMap
local function read(source)
	local identifiers = {}

	for _, identifier in ipairs(GetPlayerIdentifiers(source)) do
		local identifierType, identifierValue = identifier:match('^([^:]+):(.+)$')

		if identifierType ~= nil
			and identifierValue ~= nil
			and identifiers[identifierType] == nil then
			identifiers[identifierType] = identifierValue
		end
	end

	return identifiers
end

---@param source number
---@return VoliaPlayerIdentifierMap
function Volia.PlayerIdentifiers.read(source)
	return read(source)
end

---@param source number
---@return VoliaPlayerIdentifierMap
function Volia.PlayerIdentifiers.get(source)
	local key = tostring(source)
	local identifiers = identifiersCache[key]

	if identifiers == nil then
		identifiers = read(source)
		identifiersCache[key] = identifiers
	end

	return identifiers
end

---@param source number
---@return VoliaPlayerIdentifierMap
function Volia.PlayerIdentifiers.refresh(source)
	local identifiers = read(source)
	identifiersCache[tostring(source)] = identifiers

	return identifiers
end

---@param source number
function Volia.PlayerIdentifiers.clear(source)
	identifiersCache[tostring(source)] = nil
end

---@param identifiers VoliaPlayerIdentifierMap
---@return string|nil
function Volia.PlayerIdentifiers.getLicense(identifiers)
	return identifiers.license2 or identifiers.license
end

AddEventHandler('playerDropped', function()
	Volia.PlayerIdentifiers.clear(source)
end)
