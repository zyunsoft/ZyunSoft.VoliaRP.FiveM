local Vehicle = Volia.Vehicle
function Vehicle.presentation(vehicle)
	return {vehicleLabel=Vehicle.typeText(GetVehicleClass(vehicle)).label}
end
