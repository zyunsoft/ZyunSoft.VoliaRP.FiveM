local Map = Volia.Map

Map.register({
	name = 'casino-roof',
	kind = Map.Kind.RADAR,
	interior = 'vw_dlc_casino_roof',
	center = vec3(950.0, 40.0, 118.0),
	radarOrigin = vec2(950.0, 40.0),
	enterRadius = 200.0,
	exitRadius = 250.0,
	priority = 50,
})
