-- Runtime reservations are authoritative and never depend on client state bags.
local Ownership={}
Volia.Player.Ownership=Ownership
local connections,accounts,characters,heldCharacters={},{},{},{}
Ownership.ChangedEvent='volia:player:ownership:changed'
Ownership.connectionInUseMessage='Цей обліковий запис уже підключений до сервера.'
Ownership.characterInUseMessage='Цей персонаж уже використовується іншою ігровою сесією.'
local function playerId(player)
	local value=tonumber(player)
	return value and value>0 and value%1==0 and value or nil
end

function Ownership.isDevMode()
	local value=GetConvar('sv_devMode','false'):lower()
	return value=='true' or value=='1'
end
local function claim(lease,key)
	local owners=accounts[key]
	if not Ownership.isDevMode() then
		for owner in pairs(owners or {}) do if owner~=lease then return false end end
	end
	if not owners then owners={};accounts[key]=owners end
	owners[lease]=true;lease.keys[key]=true
	return true
end
function Ownership.reserveConnection(player,license)
	player=playerId(player)
	if not player or type(license)~='string' or license=='' then return nil end
	local lease=connections[player]
	if lease then return lease.license==license and lease or nil end
	lease={player=player,license=license,keys={},active=true}
	if not claim(lease,'license:'..license) then return nil end
	connections[player]=lease
	return lease
end
function Ownership.attachUser(lease,userId)
	return lease and lease.active and claim(lease,'user:'..userId) or false
end
function Ownership.bindConnection(lease,player)
	player=playerId(player)
	if not player then return false end
	if not lease or not lease.active or (connections[player] and connections[player]~=lease) then return false end
	if connections[lease.player]==lease then connections[lease.player]=nil end
	lease.player=player;connections[player]=lease
	return true
end
function Ownership.releaseConnection(lease)
	if not lease or not lease.active then return end
	lease.active=false
	if connections[lease.player]==lease then connections[lease.player]=nil end
	for key in pairs(lease.keys) do
		local owners=accounts[key]
		if owners then owners[lease]=nil;if not next(owners) then accounts[key]=nil end end
	end
end
function Ownership.isCharacterAvailable(player,characterId)
	player=playerId(player)
	if not player or type(characterId)~='string' or characterId=='' then return false end
	return characters[characterId]==nil or characters[characterId]==player
end
function Ownership.claimCharacter(player,characterId)
	player=playerId(player)
	if not Ownership.isCharacterAvailable(player,characterId) then return false end
	if characters[characterId]==player then return true end
	characters[characterId]=player
	heldCharacters[player]=heldCharacters[player] or {};heldCharacters[player][characterId]=true
	TriggerEvent(Ownership.ChangedEvent,characterId,player)
	return true
end
function Ownership.releaseCharacter(player,characterId)
	player=playerId(player)
	if not player or type(characterId)~='string' then return end
	if characters[characterId]~=player then return end
	characters[characterId]=nil
	if heldCharacters[player] then
		heldCharacters[player][characterId]=nil
		if not next(heldCharacters[player]) then heldCharacters[player]=nil end
	end
	TriggerEvent(Ownership.ChangedEvent,characterId,player)
end
function Ownership.releaseCharacters(player,exceptId)
	player=playerId(player)
	if not player then return end
	local ids={}
	for id in pairs(heldCharacters[player] or {}) do if id~=exceptId then ids[#ids+1]=id end end
	for _,id in ipairs(ids) do Ownership.releaseCharacter(player,id) end
end
AddEventHandler('playerDropped',function()
	local player=tonumber(source)
	Ownership.releaseConnection(connections[player])
	Ownership.releaseCharacters(player)
end)
