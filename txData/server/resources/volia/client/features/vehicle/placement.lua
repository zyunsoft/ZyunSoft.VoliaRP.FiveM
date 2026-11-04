-- Native wheel placement first; nearby road nodes are used only if the car is trapped.
local Vehicle = Volia.Vehicle
local function yes(value) return value == true or value == 1 end
local function finite(value) return type(value)=='number' and value==value and math.abs(value)<math.huge end

function Vehicle.placeOnWheels(vehicle,current)
	local origin,rotation=GetEntityCoords(vehicle),GetEntityRotation(vehicle,2)
	local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
	local radius=math.sqrt((maximum.x-minimum.x)^2+(maximum.y-minimum.y)^2)/2
	local started=GetGameTimer()
	local function active()
		return current() and Volia.Clock.elapsed(started)<Vehicle.flipPlacementWorkMilliseconds
	end
	local function roadFree(position)
		local water,waterZ=GetWaterHeightNoWaves(position.x,position.y,position.z+1)
		if yes(water) and waterZ>position.z+0.05 then return false end
		for _,pool in ipairs({'CPed','CVehicle'}) do
			for _,entity in ipairs(GetGamePool(pool)) do
				if entity~=vehicle and yes(DoesEntityExist(entity))
					and (pool~='CPed' or GetVehiclePedIsIn(entity,false)~=vehicle) then
					local p=GetEntityCoords(entity)
					local clearance=radius+0.5
					if pool=='CVehicle' then
						local low,high=GetModelDimensions(GetEntityModel(entity))
						clearance=clearance+math.sqrt((high.x-low.x)^2+(high.y-low.y)^2)/2
					end
					if math.abs(p.z-position.z)<maximum.z-minimum.z+2
						and (p.x-position.x)^2+(p.y-position.y)^2<clearance^2 then return false end
				end
			end
		end
		return true
	end
	local function place(position,heading)
		if not active() then return false end
		if position then
			RequestCollisionAtCoord(position.x,position.y,position.z)
			Wait(0)
			if not active() or not roadFree(position) then return false end
			SetEntityCoordsNoOffset(vehicle,position.x,position.y,position.z+0.2,false,false,true)
		end
		SetEntityRotation(vehicle,0.0,0.0,heading,2,true)
		SetEntityVelocity(vehicle,0.0,0.0,0.0)
		SetVehicleOnGroundProperly(vehicle,5.0)
		ActivatePhysics(vehicle)
		-- The command result is not the settled physical outcome. Confirm wheel
		-- contact even when the native could not immediately complete placement.
		local settling,stableSince=GetGameTimer(),nil
		while active() and Volia.Clock.elapsed(settling)<Vehicle.flipPlacementSettleMilliseconds do
			-- Wheel support can be valid on a slope; reject an inverted body, not terrain pitch.
			if yes(IsVehicleOnAllWheels(vehicle)) and GetEntityUprightValue(vehicle)>0
				and GetEntitySpeed(vehicle)<=1.5 then
				stableSince=stableSince or GetGameTimer()
				if Volia.Clock.elapsed(stableSince)>=200 then return true end
			else stableSince=nil end
			Wait(0)
		end
		return false
	end
	if place(nil,rotation.z) then return true end
	if not active() then return false,'cancelled' end
	local roads,seen={},{}
	for index=1,8 do
		local found,position,heading=GetNthClosestVehicleNodeWithHeading(origin.x,origin.y,origin.z,index,0,1.0,3.0)
		if yes(found) and position and finite(position.x) and finite(position.y) and finite(position.z) and finite(heading) then
			local distance=(position.x-origin.x)^2+(position.y-origin.y)^2
			local key=('%d:%d:%d'):format(math.floor(position.x),math.floor(position.y),math.floor(position.z))
			if not seen[key] and distance<=Vehicle.flipPlacementSearchRadius^2
				and math.abs(position.z-origin.z)<=Vehicle.flipPlacementMaximumHeightDifference then
				seen[key]=true;roads[#roads+1]={position=position,heading=heading,distance=distance}
			end
		end
	end
	table.sort(roads,function(a,b)return a.distance<b.distance end)
	for _,road in ipairs(roads) do
		if not active() then break end
		if place(road.position,road.heading) then return true end
	end
	-- Do not leave a failed attempt at a worse location. Never mutate after ownership loss.
	if current() then
		SetEntityCoordsNoOffset(vehicle,origin.x,origin.y,origin.z,false,false,true)
		SetEntityRotation(vehicle,rotation.x,rotation.y,rotation.z,2,true)
		SetEntityVelocity(vehicle,0.0,0.0,0.0)
		ActivatePhysics(vehicle)
	end
	return false,current() and 'wheel_support' or 'cancelled'
end
