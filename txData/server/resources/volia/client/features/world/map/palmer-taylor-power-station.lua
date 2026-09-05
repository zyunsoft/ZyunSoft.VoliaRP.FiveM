local Map = Volia.Map

local levels = {
	{ height = 66.0, zoom = 8 },
	{ height = 50.0, zoom = 7 },
	{ height = 47.0, zoom = 6 },
	{ height = 44.5, zoom = 5 },
	{ height = 41.5, zoom = 4 },
	{ height = 39.0, zoom = 3 },
	{ height = 33.0, zoom = 2 },
	{ height = 25.0, zoom = 1 },
}

local function getZoom(playerCoords)
	for _, level in ipairs(levels) do
		if playerCoords.z > level.height then
			return level.zoom
		end
	end

	return 0
end

Map.register({
	name = 'palmer-taylor-power-station',
	kind = Map.Kind.RADAR,
	interior = 'V_FakePowerStationCS503',
	center = vec3(2795.0, 1600.0, 50.0),
	radarOrigin = vec2(2795.0, 1600.0),
	enterRadius = 350.0,
	exitRadius = 425.0,
	priority = 50,
	getZoom = getZoom,
})
