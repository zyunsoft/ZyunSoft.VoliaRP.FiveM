local Map = Volia.Map

Map.register({
	name = 'bolingbroke-prison',
	kind = Map.Kind.RADAR,
	interior = 'V_FakePrison',
	center = vec3(1700.0, 2580.0, 75.0),
	radarOrigin = vec2(1700.0, 2580.0),
	enterRadius = 600.0,
	exitRadius = 700.0,
	priority = 50,
})
