local Map = Volia.Map

-- Контейнеровоз m23_2_cargoship у морі на південь від аеропорту.
-- Прив'язка схеми зі штатного fm_mission_controller_2020.
Map.register({
	name = 'cargo-ship',
	kind = Map.Kind.RADAR,
	interior = 'M23_2_DLC_INT_Ship',
	center = vec3(-399.1142, -4117.0796, 25.5485),
	radarOrigin = vec2(-399.1142, -4117.0796),
	heading = 37,
	enterRadius = 300.0,
	exitRadius = 400.0,
	priority = 50,
})
