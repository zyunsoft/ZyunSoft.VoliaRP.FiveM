local Map = Volia.Map

-- Прив'язка верхньої палуби m24_1_carrier зі штатного fm_mission_controller_2020.
Map.register({
	name = 'aircraft-carrier-zancudo',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeHeistAC',
	center = vec3(-3234.1, 3869.5, 19.09),
	radarOrigin = vec2(-3237.107, 3862.184),
	heading = 161,
	zoom = 2,
	enterRadius = 350.0,
	exitRadius = 550.0,
	priority = 150,
})
