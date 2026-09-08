local Map = Volia.Map

-- Великий контейнеровоз уздовж північного причалу Terminal.
-- Використовуємо доступну морську схему, розвернуту в протилежний бік.
-- Центр — замір на палубі; точну прив'язку контуру потрібно звірити в грі.
Map.register({
	name = 'terminal-container-ship',
	kind = Map.Kind.RADAR,
	interior = 'M23_2_DLC_INT_Ship',
	center = vec3(944.6493, -2883.8235, 19.4567),
	-- Центр корабля має припадати приблизно на позицію гравця.
	radarOrigin = vec2(1008.0, -2883.8235),
	heading = 180,
	enterRadius = 190.0,
	exitRadius = 230.0,
	priority = 50,
})
