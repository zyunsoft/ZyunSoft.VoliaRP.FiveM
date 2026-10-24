local lastAddress, running = nil, true
local function validLabel(value)
	return type(value) == 'string' and value ~= '' and value ~= 'NULL' and value ~= 'INVALID' and value or nil
end
local function streetLabel(hash)
	return type(hash) == 'number' and hash ~= 0 and validLabel(GetStreetNameFromHashKey(hash)) or nil
end
local function update(force)
	if not Volia.UI.isScreenActive('game') then return end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then return end
	local position = GetEntityCoords(ped)
	local streetHash, crossingHash = GetStreetNameAtCoord(position.x, position.y, position.z)
	local street, crossing = streetLabel(streetHash), streetLabel(crossingHash)
	local districtCode = GetNameOfZone(position.x, position.y, position.z)
	local district = validLabel(districtCode) and validLabel(GetLabelText(districtCode)) or nil
	local address = { street=street or 'Поза вулицями', district=district or 'Невідома місцевість', crossing=crossing ~= street and crossing or nil }
	local signature = address.street .. ':' .. address.district .. ':' .. (address.crossing or '')
	if force or lastAddress ~= signature then
		lastAddress = signature
		TriggerEvent('volia:address:changed', address)
	end
end
AddEventHandler('volia:player:character:spawned', function() update(true) end)
AddEventHandler('volia:ui:ready', function() update(true) end)
AddEventHandler('volia:ui:screen:applied', function() update(true) end)
CreateThread(function()
	while running do update(false); Wait(500) end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then running = false end
end)
