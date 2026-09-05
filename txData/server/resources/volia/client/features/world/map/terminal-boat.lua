local Map = Volia.Map

Map.register({
	name = 'terminal-boat',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeBoatPO1SH2A',
	center = vec3(1240.0, -2970.0, 20.0),
	radarOrigin = vec2(1240.0, -2970.0),
	enterRadius = 160.0,
	exitRadius = 210.0,
	priority = 50,
})
