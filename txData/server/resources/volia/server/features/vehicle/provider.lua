local Vehicle = Volia.Vehicle

-- Replace this provider with the vehicle service when that service exists.
-- Unknown entities deliberately remain external and are never persisted here.
local provider = { find = function(_) return nil end }
function Vehicle.setProvider(value)
	assert(type(value) == 'table' and type(value.find) == 'function', 'Invalid vehicle provider')
	provider = value
end
function Vehicle.resolve(entity)
	if type(entity) ~= 'number' or entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then return nil end
	local model = GetEntityModel(entity)
	local record = provider.find({ entity = entity, model = model })
	if record ~= nil and type(record) ~= 'table' then return nil end
	local class = record and record.class or (type(GetVehicleClass) == 'function' and GetVehicleClass(entity) or nil)
	local vehicleType = type(GetVehicleType) == 'function' and GetVehicleType(entity) or nil
	local plate = type(GetVehicleNumberPlateText) == 'function' and GetVehicleNumberPlateText(entity) or nil
	return {
		entity = entity,
		id = record and record.id or nil,
		model = model,
		class = class,
		type = vehicleType,
		name = record and record.name or nil,
		plate = plate,
		owner = record and record.owner or nil,
		source = record and 'managed' or 'external',
		fuel = Vehicle.State.get(entity,'fuel') or (record and record.fuel or nil),
	}
end
