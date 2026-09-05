local Map = Volia.Map

-- Припаркований контейнеровоз cargoship у міському порту.
-- Прив'язка неушкодженого корабля зі штатного docks_heista.
Map.register({
	name = 'port-cargo-ship',
	kind = Map.Kind.RADAR,
	interior = 'v_fakeboatpo1sh1',
	center = vec3(-165.34, -2350.03, 20.0),
	radarOrigin = vec2(-165.34, -2350.03),
	enterRadius = 200.0,
	exitRadius = 250.0,
	priority = 50,
})
