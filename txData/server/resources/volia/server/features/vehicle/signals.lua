local Signals = Volia.Vehicle.Signals

Volia.UI.Requests.register('vehicle-signals-toggle', function(player, data, done)
	if type(data)~='table' or not Signals.toggle('off', data.signal)
		or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0 then
		return done({ok=false,error='Некоректний запит поворотників.'})
	end
	local character = Volia.Player.Context.getPlaying(player)
	local ped, vehicle = GetPlayerPed(player), NetworkGetEntityFromNetworkId(data.networkId)
	if not character or not Volia.Player.Actions.allows('vehicle',{player=player})
		or not ped or ped==0 or not vehicle or vehicle==0 or not DoesEntityExist(ped) or not DoesEntityExist(vehicle)
		or GetEntityHealth(ped)<=0 or GetEntityType(vehicle)~=2
		or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(vehicle)
		or GetVehiclePedIsIn(ped,false)~=vehicle or GetPedInVehicleSeat(vehicle,-1)~=ped then
		return done({ok=false,error='Керувати поворотниками може лише водій.'})
	end
	if not Volia.Cooldowns.take('vehicle:signals',4,4,player) then return done({ok=false,cooldown=true}) end
	local State = Volia.Vehicle.State
	local mode = Signals.toggle(State.get(vehicle,'signals'), data.signal)
	State.set(vehicle,'signals',mode)
	done({ok=true,mode=mode})
end)
