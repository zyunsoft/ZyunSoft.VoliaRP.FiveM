local Map = Volia.Map

local function getZoom(playerCoords)
	if playerCoords.z <= 178.9 then
		return 0
	end

	if playerCoords.z <= 188.7 then
		return 1
	end

	return 2
end

Map.register({
	name = 'kortz-center',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeKortzCenter',
	center = vec3(-2250.0, 300.0, 180.0),
	radarOrigin = vec2(-2250.0, 300.0),
	enterRadius = 300.0,
	exitRadius = 375.0,
	priority = 50,
	getZoom = getZoom,
})
