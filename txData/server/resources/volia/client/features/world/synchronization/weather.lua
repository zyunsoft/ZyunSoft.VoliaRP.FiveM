local stateKey = Volia.World.Weather.StateKey
local currentWeatherType = nil
local lastLoggedProfile = nil

local function applyWeather(current)
	if current == nil then
		return
	end

	if current.weatherType ~= currentWeatherType then
		SetWeatherTypeNowPersist(current.weatherType)
		currentWeatherType = current.weatherType
	end

	SetRainLevel(current.rainLevel)
	SetSnowLevel(current.snowLevel)
	SetCloudsAlpha(current.cloudsAlpha)
	SetWind(current.windStrength)
	SetWindSpeed(current.windSpeedMetersPerSecond)
	SetWindDirection(current.windDirectionRadians)
	SetDeepOceanScaler(current.deepOceanScaler)
	SetForcePedFootstepsTracks(current.forcePedFootstepsTracks)
	SetForceVehicleTrails(current.forceVehicleTrails)

	local profile = ('%s|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.3f|%.2f|%s|%s'):format(
		current.weatherType,
		current.temperatureCelsius,
		current.feelsLikeCelsius,
		current.rainLevel,
		current.snowLevel,
		current.cloudsAlpha,
		current.windStrength,
		current.windSpeedMetersPerSecond,
		current.windDirectionRadians,
		current.deepOceanScaler,
		tostring(current.forcePedFootstepsTracks),
		tostring(current.forceVehicleTrails))
	if profile ~= lastLoggedProfile then
		lastLoggedProfile = profile
		Volia.Logger.info(('Застосовано погоду %s: температура %.1f °C, відчувається як %.1f °C, дощ %.2f, сніг %.2f, хмарність %.2f, вітер %.2f м/с (сила %.2f), напрямок %.3f рад, океан %.2f, сліди: пішки=%s транспорт=%s.'):format(
			current.weatherType,
			current.temperatureCelsius,
			current.feelsLikeCelsius,
			current.rainLevel,
			current.snowLevel,
			current.cloudsAlpha,
			current.windSpeedMetersPerSecond,
			current.windStrength,
			current.windDirectionRadians,
			current.deepOceanScaler,
			tostring(current.forcePedFootstepsTracks),
			tostring(current.forceVehicleTrails)))
	end
end

AddStateBagChangeHandler(stateKey, 'global', function(_, _, current)
	applyWeather(current)
end)

CreateThread(function()
	applyWeather(GlobalState[stateKey])
end)
