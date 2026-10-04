local Map = Volia.Map

Map.register({
	name = 'casino-roof',
	kind = Map.Kind.RADAR,
	interior = 'vw_dlc_casino_roof',
	center = vec3(950.1884, 35.6116, 107.6969),
	radarOrigin = vec2(950.1884, 35.6116),
	minHeight = 104.0,
	maxHeight = 138.0,
	enterRadius = 200.0,
	exitRadius = 250.0,
	priority = 50,
})
