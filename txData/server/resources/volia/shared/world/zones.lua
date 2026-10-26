Volia = Volia or {}
Volia.World = Volia.World or {}
local Zones = { StatePrefix = 'volia:zones:player:', PublicBucket = 0 }
Volia.World.Zones = Zones

Zones.Types = {
	normal = { priority = 0, ghost = false, canAttack = true, canEquipWeapon = true },
	yellow = { priority = 10, ghost = false, canAttack = true, canEquipWeapon = true },
	green = { priority = 20, ghost = true, canAttack = false, canEquipWeapon = false },
}
function Zones.finite(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end
function Zones.heightBounds(zone)
	if type(zone) ~= 'table' then return nil end
	if zone.minZ ~= nil or zone.maxZ ~= nil then
		if Zones.finite(zone.minZ) and Zones.finite(zone.maxZ) and zone.minZ < zone.maxZ then return zone.minZ, zone.maxZ end
		return nil
	end
	if type(zone.points) ~= 'table' or #zone.points < 4 then return nil end
	local bottom, top = math.huge, -math.huge
	for _, point in ipairs(zone.points) do
		if type(point) ~= 'table' and type(point) ~= 'vector3' or not Zones.finite(point.z) then return nil end
		bottom, top = math.min(bottom, point.z), math.max(top, point.z)
	end
	local depth, height = zone.depth or 3, zone.height or 6
	if not Zones.finite(depth) or not Zones.finite(height) or depth < 0 or height < 0 then return nil end
	bottom, top = bottom - depth, top + height
	if bottom >= top then return nil end
	return bottom, top
end
function Zones.contains(zone, position, bucket)
	if type(zone) ~= 'table' or Zones.Types[zone.type] == nil
		or bucket ~= Zones.PublicBucket or zone.bucket ~= Zones.PublicBucket
		or type(position) ~= 'table' and type(position) ~= 'vector3' then return false end
	local points = zone.points
	local minZ, maxZ = Zones.heightBounds(zone)
	if type(points) ~= 'table' or #points < 4
		or minZ == nil then return false end
	for _, key in ipairs({ 'x', 'y', 'z' }) do
		if not Zones.finite(position[key]) then return false end
	end
	if position.z < minZ or position.z > maxZ then return false end
	local area = 0
	for i, point in ipairs(points) do
		if type(point) ~= 'table' and type(point) ~= 'vector3' or not Zones.finite(point.x) or not Zones.finite(point.y)
			or point.z ~= nil and not Zones.finite(point.z) then return false end
		local nextPoint = points[i % #points + 1]
		if type(nextPoint) ~= 'table' and type(nextPoint) ~= 'vector3' or not Zones.finite(nextPoint.x) or not Zones.finite(nextPoint.y) then return false end
		area = area + point.x * nextPoint.y - nextPoint.x * point.y
	end
	if math.abs(area) < 0.000001 then return false end
	local inside = false
	for i, point in ipairs(points) do
		local other = points[i % #points + 1]
		local dx, dy = other.x - point.x, other.y - point.y
		local length = math.sqrt(dx * dx + dy * dy)
		-- Межа належить зоні, включно з вершинами та горизонтальними ребрами.
		if length > 0 and math.abs((position.x-point.x)*dy - (position.y-point.y)*dx) <= 0.000001 * length
			and position.x >= math.min(point.x,other.x)-0.000001 and position.x <= math.max(point.x,other.x)+0.000001
			and position.y >= math.min(point.y,other.y)-0.000001 and position.y <= math.max(point.y,other.y)+0.000001 then return true end
		if (point.y > position.y) ~= (other.y > position.y)
			and position.x < point.x + (position.y-point.y)*dx/dy then inside = not inside end
	end
	return inside
end
function Zones.resolve(definitions, position, bucket)
	local best
	for _, zone in ipairs(definitions) do
		if type(zone) == 'table' and type(zone.id) == 'string' and zone.id ~= '' and Zones.contains(zone, position, bucket) then
			local rank = Zones.Types[zone.type].priority
			local previous = best and Zones.Types[best.type].priority or -1
			local zonePriority = Zones.finite(zone.priority) and zone.priority or 0
			local bestPriority = best and Zones.finite(best.priority) and best.priority or 0
			if rank > previous or rank == previous and (zonePriority > bestPriority
				or zonePriority == bestPriority and zone.id < best.id) then best = zone end
		end
	end
	return best
end
function Zones.policy(state)
	return Zones.Types[type(state) == 'table' and state.type or 'normal'] or Zones.Types.normal
end
