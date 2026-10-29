Volia = Volia or {}
Volia.Player = Volia.Player or {}
local SpawnPosition = {}
Volia.Player.SpawnPosition = SpawnPosition

local horizontalTolerance = 3.0
local verticalTolerance = 1.5
local waterTolerance = 2.0

local function finite(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

local function nearby(first, second)
	return (first.x - second.x)^2 + (first.y - second.y)^2 <= horizontalTolerance^2
end

local function point(value)
	return type(value) == 'table' or type(value) == 'vector3'
end

function SpawnPosition.validate(saved, current, confirmed)
	if not point(saved) or not point(current) or (confirmed ~= nil and not point(confirmed)) then return false end
	for _, point in ipairs({saved, current}) do
		if not finite(point.x) or not finite(point.y) or not finite(point.z) then return false end
	end
	if not nearby(saved, current) then return false end
	if confirmed ~= nil and (not finite(confirmed.x) or not finite(confirmed.y) or not finite(confirmed.z)
		or not nearby(confirmed, current) or math.abs(current.z - confirmed.z) > verticalTolerance) then
		return false
	end
	if current.z <= saved.z + verticalTolerance then return true end
	-- Підняття дозволене лише в межах відомої водної ділянки до її окремо заданого рівня.
	for _, water in ipairs(Volia.World.WaterSurfaces) do
		if saved.x >= water[1] and saved.x <= water[2] and saved.y >= water[3] and saved.y <= water[4]
			and saved.z < water[5] and math.abs(current.z - water[5]) <= waterTolerance then
			return true
		end
	end
	return false
end
