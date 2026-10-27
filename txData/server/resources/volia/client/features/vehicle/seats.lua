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
function Seats.available(vehicle)
	local result={}
	for seat=-1,Seats.limit(vehicle) do
		if yes(IsVehicleSeatFree(vehicle,seat)) then result[#result+1]=seat end
	end
	return result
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
