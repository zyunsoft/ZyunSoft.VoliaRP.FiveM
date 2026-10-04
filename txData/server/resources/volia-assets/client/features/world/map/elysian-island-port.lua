local Map = Volia.Map

local function getZoom(playerCoords)
	if playerCoords.z < 9.7796 then
		return 0
	end

	if playerCoords.z < 16.0 then
		return 1
	end

	return 2
end

Map.register({
	name = 'elysian-island-port',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeWarehousePO103',
	center = vec3(40.0, -2720.0, 10.0),
	radarOrigin = vec2(40.0, -2720.0),
	enterRadius = 160.0,
	exitRadius = 210.0,
	priority = 50,
	getZoom = getZoom,
})
