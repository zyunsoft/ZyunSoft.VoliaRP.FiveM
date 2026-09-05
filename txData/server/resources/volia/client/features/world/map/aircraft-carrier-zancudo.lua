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

local function getRadarOrigin(_, _, zoom)
	if zoom <= 0 then
		return vec2(-3240.799, 3862.184)
	end

	return vec2(-3237.107, 3862.184)
end

-- Прив'язка верхньої палуби m24_1_carrier зі штатного fm_mission_controller_2020.
Map.register({
	name = 'aircraft-carrier-zancudo',
	kind = Map.Kind.RADAR,
	interior = 'V_FakeHeistAC',
	center = vec3(-3234.1, 3869.5, 19.09),
	radarOrigin = vec2(-3237.107, 3862.184),
	heading = 161,
	zoom = 2,
	getZoom = getZoom,
	getRadarOrigin = getRadarOrigin,
	enterRadius = 350.0,
	exitRadius = 550.0,
	priority = 150,
})
