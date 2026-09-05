local Map = Volia.Map

local function getZoom(playerCoords)
	if playerCoords.z <= 4.0 then return 0 end
	if playerCoords.z <= 6.3 then return 1 end
	if playerCoords.z <= 9.5 then return 2 end
	if playerCoords.z <= 13.1 then return 3 end
	return 4
end

-- gr_heist_yacht2 повторює оригінальну яхту без повороту та зміни висоти.
-- Зсув (+654.731, +7773.9678) розраховано за положеннями її п'яти інтер'єрів.
Map.register({
	name = 'paleto-bay-yacht',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeHeistYacht',
	center = vec3(-1411.292, 6749.732, 10.0),
	radarOrigin = vec2(-1411.292, 6749.732),
	enterRadius = 125.0,
	exitRadius = 175.0,
	priority = 50,
	getZoom = getZoom,
})
