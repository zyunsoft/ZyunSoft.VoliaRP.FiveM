local Map = Volia.Map

local function getZoom(playerCoords)
	if playerCoords.z <= 3.0 then return -1 end
	if playerCoords.z <= 7.3 then return 0 end
	if playerCoords.z <= 12.6 then return 1 end
	if playerCoords.z <= 15.724 then return 2 end
	if playerCoords.z <= 18.756 then return 3 end
	if playerCoords.z <= 21.73 then return 4 end
	if playerCoords.z <= 24.633 then return 5 end
	if playerCoords.z <= 27.64 then return 6 end
	if playerCoords.z <= 32.756 then return 7 end
	if playerCoords.z <= 52.938 then return 8 end
	return 2
end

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
	getZoom = getZoom,
	enterRadius = 350.0,
	exitRadius = 550.0,
	-- Локальна схема корабля має перевагу над зоною виходу з Кайо-Періко.
	priority = 150,
})
