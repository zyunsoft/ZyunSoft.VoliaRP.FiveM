local Map = Volia.Map

-- Менше судно без контейнерів на східному боці Elysian Island.
-- Використовуємо морську схему без портових драбин і кранів.
Map.register({
	name = 'elysian-island-freighter',
	kind = Map.Kind.RADAR,
	interior = 'M23_2_DLC_INT_Ship',
	center = vec3(491.4673, -2912.3708, 8.8031),
	-- Візуальна прив'язка: на 40 м західніше початкового заміру.
	radarOrigin = vec2(451.4673, -2912.3708),
	-- Схема морського судна при 0° лежить горизонтально, носом на схід.
	heading = 0,
	enterRadius = 110.0,
	exitRadius = 145.0,
	priority = 50,
})
