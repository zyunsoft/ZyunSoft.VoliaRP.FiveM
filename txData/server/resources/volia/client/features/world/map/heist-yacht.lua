local Map = Volia.Map

local function getZoom(playerCoords)
	if playerCoords.z <= 4.0 then return 0 end
	if playerCoords.z <= 6.3 then return 1 end
	if playerCoords.z <= 9.5 then return 2 end
	if playerCoords.z <= 13.1 then return 3 end
	return 4
end

Map.register({
	name = 'heist-yacht',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeHeistYacht',
	center = vec3(-2066.022949, -1024.235962, 10.0),
	radarOrigin = vec2(-2066.022949, -1024.235962),
	enterRadius = 125.0,
	exitRadius = 175.0,
	priority = 50,
	getZoom = getZoom,
})
