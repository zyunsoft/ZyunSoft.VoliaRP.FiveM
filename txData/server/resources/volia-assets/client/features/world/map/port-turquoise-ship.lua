local Map = Volia.Map

-- Бірюзове судно біля західного причалу. Центр — замір на палубі.
-- Повторно використовуємо схему контейнеровоза; прив'язка потребує звірки в грі.
Map.register({
	name = 'port-turquoise-ship',
	kind = Map.Kind.RADAR,
	interior = 'v_fakeboatpo1sh1',
	center = vec3(-454.2199, -2656.6416, 12.6624),
	-- Від причалу до води (-10, +10 м), потім на 10 м до носа на північний схід.
	radarOrigin = vec2(-457.1488, -2639.5705),
	heading = 45,
	enterRadius = 170.0,
	exitRadius = 210.0,
	priority = 50,
})
