local Map = Volia.Map

-- Радарна схема авіаносця, яку використовує штатна карта GTA V.
-- IPL авіаносця завантажується bob74_ipl.
Map.register({
	name = 'aircraft-carrier',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeHeistAC',
	center = vec3(3082.3117, -4717.1191, 15.2622),
	-- Прив'язка радарної схеми з Minimap radar.asi, окремо від центру зони.
	radarOrigin = vec2(3050.0, -4650.0),
	heading = 0,
	enterRadius = 350.0,
	exitRadius = 550.0,
	-- Локальна схема корабля має перевагу над зоною виходу з Кайо-Періко.
	priority = 150,
})
