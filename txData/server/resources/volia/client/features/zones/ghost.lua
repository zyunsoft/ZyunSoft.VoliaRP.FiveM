local Zones = Volia.World.Zones
local running, releaseProtection = true, nil
local scene = { actors={}, targets={} }
local frameRunning = false
local lastPed = 0
local function nativeBoolean(value) return value == true or value == 1 end
local function valid(entity) return entity ~= 0 and nativeBoolean(DoesEntityExist(entity)) end
local function refreshProtection()
	local enabled = Zones.isLocalGhost()
	if enabled and releaseProtection == nil then releaseProtection = Volia.Player.Protection.acquire('zones:green', {noRagdoll=true}) end
	if not enabled and releaseProtection ~= nil then releaseProtection(); releaseProtection = nil end
end
local cellSize=100
local function scanScene()
 local actors={}
 for _,player in ipairs(GetActivePlayers())do
  local state=GlobalState[Zones.StatePrefix..GetPlayerServerId(player)]
  if Zones.policy(state).ghost and(player~=PlayerId()or Zones.isLocalGhost())then
   local ped=GetPlayerPed(player)
   if valid(ped)then actors[#actors+1]=ped end
  end
 end
 local positions,grid={},{}
 if #actors>0 then
  for _,pool in ipairs({'CPed','CVehicle'})do
   for _,entity in ipairs(GetGamePool(pool))do
    if not positions[entity]and valid(entity)then
     local p=GetEntityCoords(entity);positions[entity]=p
     local x,y=math.floor(p.x/cellSize),math.floor(p.y/cellSize)
     local column=grid[x]or{};grid[x]=column
     local cell=column[y]or{};column[y]=cell;cell[#cell+1]=entity
    end
   end
  end
 end
 local nearby={}
 for _,actor in ipairs(actors)do
  local p=positions[actor]or GetEntityCoords(actor)
  local x,y=math.floor(p.x/cellSize),math.floor(p.y/cellSize)
  local targets={};nearby[actor]=targets
  for cx=x-1,x+1 do
   local column=grid[cx]
   if column then for cy=y-1,y+1 do
    for _,target in ipairs(column[cy]or{})do
     local q=positions[target]
     if target~=actor and(p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2<cellSize^2 then targets[#targets+1]=target end
    end
   end end
  end
 end
 scene={actors=actors,targets=nearby};lastPed=PlayerPedId()
end
local function collisions()
 -- Cache native facts within this frame, never across seat/ownership changes.
 local entities,pairsDone={},{}
 local function entity(handle)
  if entities[handle]~=nil then return entities[handle]end
  local value=false
  if valid(handle)then
   local isPed=nativeBoolean(IsEntityAPed(handle))
   value={vehicle=isPed and GetVehiclePedIsIn(handle,false)or 0}
  end
  entities[handle]=value;return value
 end
 local function separate(first,second)
  local a,b=math.min(first,second),math.max(first,second)
  local row=pairsDone[a]
  if row and row[b]then return end
  if not row then row={};pairsDone[a]=row end;row[b]=true
  SetEntityNoCollisionEntity(first,second,true)
  SetEntityNoCollisionEntity(second,first,true)
 end
 for _,ped in ipairs(scene.actors)do
  local own=entity(ped)
  if own and(ped~=PlayerPedId()or Zones.isLocalGhost())then
   local vehicle=own.vehicle
   -- Only a Green driver controls the vehicle's collision policy.
   local driverVehicle=vehicle~=0 and GetPedInVehicleSeat(vehicle,-1)==ped and vehicle or nil
   for _,target in ipairs(scene.targets[ped]or{})do
    if target~=ped and target~=vehicle then
     local other=entity(target)
     if other and not(vehicle~=0 and other.vehicle==vehicle)then
      separate(ped,target)
      if driverVehicle then separate(driverVehicle,target)end
     end
    end
   end
  end
 end
end
local blockedControls = { 24,25,37,45,47,58,68,69,70,91,92,99,100,114,115,116,140,141,142,143,257,263,264,331 }
for control=157,165 do blockedControls[#blockedControls+1] = control end
local function ensureFrameLoop()
	if not running or frameRunning or not Zones.isLocalGhost() and #scene.actors == 0 then return end
	frameRunning = true
	CreateThread(function()
		while running and (Zones.isLocalGhost() or #scene.actors > 0) do
			refreshProtection()
			if lastPed ~= PlayerPedId() then scanScene(); lastPed = PlayerPedId() end
			if Zones.isLocalGhost() then
				Volia.Player.Protection.refresh()
				DisablePlayerFiring(PlayerId(), true)
				for _, control in ipairs(blockedControls) do DisableControlAction(0, control, true) end
				local ped = PlayerPedId()
				if valid(ped) then SetCurrentPedWeapon(ped, GetHashKey('WEAPON_UNARMED'), true) end
			end
			if #scene.actors > 0 then collisions() end
			Wait(0)
		end
		frameRunning = false
	end)
end
local function updateScene()
	if not running then return end
	refreshProtection()
	scanScene()
	ensureFrameLoop()
end
AddEventHandler('volia:zones:local-changed', updateScene)
AddEventHandler('volia:zones:scene-changed', updateScene)
CreateThread(function()
	while running do updateScene(); Wait(250) end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	running = false
	if releaseProtection then releaseProtection(); releaseProtection = nil end
	scene = { actors={}, targets={} }
end)
