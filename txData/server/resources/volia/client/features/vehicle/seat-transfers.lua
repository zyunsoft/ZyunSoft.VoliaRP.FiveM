local Vehicle, UI, Menus = Volia.Vehicle, Volia.UI, Volia.ContextMenus
local menuId='vehicle-interior'
local activeSteps={}
local function yes(value) return value==true or value==1 end
local binding
for _,item in ipairs(UI.Contracts.keyBindings) do if item.event=='volia:context-menu:personal:toggle' then binding=item;break end end
local function context()
	local ped=PlayerPedId()
	local vehicle=GetVehiclePedIsIn(ped,false)
	local seats={}
	for seat=-1,Vehicle.Seats.limit(vehicle) do
		local occupant=GetPedInVehicleSeat(vehicle,seat)
		seats[#seats+1]={seat=seat,state=occupant==ped and 'current' or occupant==0 and 'free' or yes(IsPedAPlayer(occupant)) and 'player' or 'npc'}
	end
	local data=Vehicle.presentation(vehicle)
	data.networkId=NetworkGetNetworkIdFromEntity(vehicle);data.seats=seats
	data.driver=GetPedInVehicleSeat(vehicle,-1)==ped
	data.hotwire=Vehicle.Hotwiring and Vehicle.Hotwiring.available(vehicle) or false
	return data
end
Menus.register(menuId,{
	sessionKey=function() local ped=PlayerPedId();local v=GetVehiclePedIsIn(ped,false);return ped..':'..v..':'..(v~=0 and GetEntityModel(v) or 0) end,
	control=binding.control,presentation='strip',validateBeforeAction=true,
	canOpen=function()
		local ped=PlayerPedId()
		return UI.isGameplayInputAvailable() and not yes(IsEntityDead(ped)) and not yes(IsPlayerSwitchInProgress())
			and GetVehiclePedIsIn(ped,false)~=0
	end,
	context=context,
})
Volia.UI.callback('vehicle-seat-transfer',function(data,done)
	local ped=PlayerPedId();local vehicle=GetVehiclePedIsIn(ped,false)
	if not Menus.canAct(menuId) or vehicle==0 or type(data)~='table' or data.networkId~=NetworkGetNetworkIdFromEntity(vehicle) then
		return done({ok=false,error='Контекст транспортного меню змінився.'})
	end
	if Vehicle.Seatbelt.state(ped,vehicle)==true then return done({ok=false,error='Спочатку відстебніть пасок безпеки.'}) end
	if not Volia.Cooldowns.tryAction(Vehicle.actionCooldownKey,Vehicle.actionCooldownMilliseconds) then return done({ok=true,cooldown=true}) end
	data.seatLimit=Vehicle.Seats.limit(vehicle)
	Menus.close()
	UI.requestServer('vehicle-seat-transfer-request',data,done)
end)
AddEventHandler('volia:player:character:loading',function() activeSteps={} end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource==GetCurrentResourceName() then activeSteps={} end
end)
RegisterNetEvent('volia:vehicle:seat-transfer:step',function(data)
	if source~=65535 or type(data)~='table' or type(data.id)~='string' or type(data.sequence)~='number' then return end
	local ped=PlayerPedId();local vehicle=NetworkGetEntityFromNetworkId(data.networkId)
	local marker={};activeSteps[data.id]=marker
	SetTimeout(UI.Contracts.vehicleSeats.stepTimeoutMs,function()
		if activeSteps[data.id]==marker then activeSteps[data.id]=nil end
	end)
	local received=GetGameTimer()
	local function valid(waitingForInput)
		return activeSteps[data.id]==marker and Volia.Clock.elapsed(received)<UI.Contracts.vehicleSeats.stepTimeoutMs
			and PlayerPedId()==ped and UI.isScreenActive('game') and (waitingForInput or UI.isGameplayInputAvailable()) and not yes(IsEntityDead(ped))
			and yes(DoesEntityExist(vehicle)) and GetEntityModel(vehicle)==data.model
			and GetEntitySpeed(vehicle)<=UI.Contracts.vehicleSeats.maximumTransferSpeed
			and Vehicle.Seats.isSeated(ped,vehicle,data.from) and data.target>=-1 and data.target<=Vehicle.Seats.limit(vehicle)
			and GetPedInVehicleSeat(vehicle,data.target)==0 and yes(IsVehicleSeatFree(vehicle,data.target))
			and Vehicle.Seatbelt.state(ped,vehicle)~=true
	end
	CreateThread(function()
		while valid(true) and not UI.isGameplayInputAvailable() do Wait(0)end
		if not valid() then return end
		UI.requestServer('vehicle-seat-transfer-step',{id=data.id,sequence=data.sequence},function(result)
			if not result or not result.ok or not valid() then return end
			-- Both endpoints are actual seats in the occupied vehicle. Never eject or move outside.
			Vehicle.Engine.captureEntry(vehicle,data.target)
			SetPedIntoVehicle(ped,vehicle,data.target)
			Menus.refresh(menuId)
		end)
	end)
end)
RegisterNetEvent('volia:vehicle:seat-transfer:end',function(data)
	if source==65535 and type(data)=='table' then
		activeSteps[data.id]=nil
	end
end)
CreateThread(function()
	local previous
	while true do
		if Menus.canAct(menuId) then
			local next=json.encode(context())
			if next~=previous then previous=next;Menus.refresh(menuId) end
		else previous=nil end
		Wait(200)
	end
end)
