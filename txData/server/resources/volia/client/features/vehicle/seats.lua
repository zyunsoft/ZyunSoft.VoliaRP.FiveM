local Seats = {}
Volia.Vehicle.Seats = Seats
local function yes(value) return value == true or value == 1 end

function Seats.limit(vehicle)
	local ok, passengers = pcall(function() return GetVehicleMaxNumberOfPassengers(vehicle) end)
	if ok and type(passengers)=='number' and passengers>=0 then return math.min(15, math.floor(passengers)-1) end
	local modelOk, count = pcall(function() return GetVehicleModelNumberOfSeats(GetEntityModel(vehicle)) end)
	if not modelOk or type(count)~='number' or count<1 then return -2 end
	return math.min(15, math.floor(count)-2)
end
-- Seat names belong to the vehicle model context, shared by entry and transfers.
function Seats.label(vehicle,seat)
	local class=GetVehicleClass(vehicle)
	if seat==-1 then
		return (class==15 or class==16) and 'Місце пілота' or 'Водійське місце'
	end
	if class==8 or class==13 then return 'Пасажирське місце' end
	if class==14 or class==15 or class==16 or class==21 then return ('Пасажирське місце %d'):format(seat+1) end
	if seat==0 then return 'Переднє пасажирське місце' end
	if seat==1 then return 'Заднє ліве місце' end
	if seat==2 then return 'Заднє праве місце' end
	return ('Пасажирське місце %d'):format(seat+1)
end
function Seats.available(vehicle)
	local result={}
	for seat=-1,Seats.limit(vehicle) do
		if yes(IsVehicleSeatFree(vehicle,seat)) then result[#result+1]=seat end
	end
	return result
end
local frontBones={[-1]='seat_dside_f',[0]='seat_pside_f'}
local function seatPosition(vehicle,seat,limit)
	local boneName=frontBones[seat]
	if not boneName then
		local row=math.floor((seat-1)/2)
		boneName=(seat%2==1 and 'seat_dside_r' or 'seat_pside_r')..(row>0 and tostring(row) or '')
	end
	local bone=GetEntityBoneIndexByName(vehicle,boneName)
	if bone==-1 and seat==0 then bone=GetEntityBoneIndexByName(vehicle,'seat_r') end
	if bone~=-1 then return GetWorldPositionOfEntityBone(vehicle,bone) end
	-- Custom models can omit standard seat bones. Estimate rows within the body
	-- instead of reverting to an unconditional preference for the front seats.
	local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
	local rows=math.max(1,math.ceil((limit+2)/2))
	local row=math.floor((seat+1)/2)
	local x=minimum.x+(maximum.x-minimum.x)*(seat%2==1 and 0.25 or 0.75)
	local y=minimum.y+(maximum.y-minimum.y)*(rows==1 and 0.6 or 0.65-0.3*row/(rows-1))
	return GetOffsetFromEntityInWorldCoords(vehicle,x,y,(minimum.z+maximum.z)*0.5)
end
function Seats.entryPosition(vehicle,seat,limit)
	-- Pick by the doorway the player stands beside, not the seat cushion
	-- inside the cabin. This also keeps zones stable when a door swings open.
	if seat>=-1 and seat<=2 and yes(IsThisModelACar(GetEntityModel(vehicle)))
		and Volia.Vehicle.State.doorExists(vehicle,seat+1) then
		local point=GetEntryPositionOfDoor(vehicle,seat+1)
		local center=GetEntityCoords(vehicle)
		if point then
			local squared=(point.x-center.x)^2+(point.y-center.y)^2
			if squared>0.01 and squared<=64 and math.abs(point.z-center.z)<=4 then return point end
		end
	end
	return seatPosition(vehicle,seat,limit or Seats.limit(vehicle))
end
function Seats.nearest(ped,vehicle)
	local seats=Seats.available(vehicle)
	if #seats==0 then return nil end
	local position=GetEntityCoords(ped)
	local nearest,distance
	local limit=Seats.limit(vehicle)
	for _,seat in ipairs(seats) do
		local point=Seats.entryPosition(vehicle,seat,limit)
		local squared=(point.x-position.x)^2+(point.y-position.y)^2+(point.z-position.z)^2
		if not distance or squared<distance-0.000001 then nearest,distance=seat,squared end
	end
	return nearest
end
function Seats.isSeated(ped, vehicle, seat)
	return GetVehiclePedIsIn(ped,false)==vehicle and GetPedInVehicleSeat(vehicle,seat)==ped
		and not yes(IsPedGettingIntoAVehicle(ped))
end
function Seats.isAvailableTo(ped, vehicle, seat)
	local occupant=GetPedInVehicleSeat(vehicle,seat)
	return occupant==ped or (occupant==0 and yes(IsVehicleSeatFree(vehicle,seat)))
end
function Seats.directPassenger(vehicle,seat)
	return seat>=0 and not yes(IsThisModelACar(GetEntityModel(vehicle)))
end
