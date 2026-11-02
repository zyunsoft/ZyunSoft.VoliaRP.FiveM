local stateKey = Volia.World.Weather.StateKey
local currentWeatherType = nil
local lastLoggedProfile = nil
local presentationOverride

local function applyWeather(current, force)
	if current == nil and presentationOverride == nil then
		ClearOverrideWeather()
		ClearWeatherTypePersist()
		currentWeatherType = nil
		return false
	end

	local isPresentationOverride = presentationOverride ~= nil
	local weatherType = isPresentationOverride and presentationOverride.weatherType
		or (current ~= nil and current.weatherType)
	if weatherType == nil then return false end

	if force == true or weatherType ~= currentWeatherType then
		SetWeatherTypePersist(weatherType)
		SetWeatherTypeNow(weatherType)
		SetWeatherTypeNowPersist(weatherType)
		currentWeatherType = weatherType
	end

	if isPresentationOverride then
		SetOverrideWeather(weatherType)
		ClearCloudHat()
	else
		ClearOverrideWeather()
	end

	local rainLevel = isPresentationOverride and 0 or current.rainLevel
	local snowLevel = isPresentationOverride and 0 or current.snowLevel
	local cloudsAlpha = isPresentationOverride and 0 or current.cloudsAlpha
	local windStrength = isPresentationOverride and 0 or current.windStrength
	local windSpeed = isPresentationOverride and 0 or current.windSpeedMetersPerSecond
	local windDirection = isPresentationOverride and 0 or current.windDirectionRadians
	SetRainLevel(rainLevel)
	SetSnowLevel(snowLevel)
	SetCloudsAlpha(cloudsAlpha)
	SetWind(windStrength)
	SetWindSpeed(windSpeed)
	SetWindDirection(windDirection)
	SetDeepOceanScaler(current ~= nil and current.deepOceanScaler or 1.0)
	SetForcePedFootstepsTracks(not isPresentationOverride and current ~= nil and current.forcePedFootstepsTracks or false)
	SetForceVehicleTrails(not isPresentationOverride and current ~= nil and current.forceVehicleTrails or false)

	if current == nil then return true end

	local forceFootsteps = not isPresentationOverride and current.forcePedFootstepsTracks or false
	local forceVehicleTrails = not isPresentationOverride and current.forceVehicleTrails or false
	local profile = ('%s|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.3f|%.2f|%s|%s'):format(
		weatherType,
		current.temperatureCelsius,
		current.feelsLikeCelsius,
		rainLevel,
		snowLevel,
		cloudsAlpha,
		windStrength,
		windSpeed,
		windDirection,
		current.deepOceanScaler,
		tostring(forceFootsteps),
		tostring(forceVehicleTrails))
	if profile ~= lastLoggedProfile then
		lastLoggedProfile = profile
		Volia.Logger.debug(('Застосовано погоду %s: температура %.1f °C, відчувається як %.1f °C, дощ %.2f, сніг %.2f, хмарність %.2f, вітер %.2f м/с (сила %.2f), напрямок %.3f рад, океан %.2f, сліди: пішки=%s транспорт=%s.'):format(
			weatherType,
			current.temperatureCelsius,
			current.feelsLikeCelsius,
			rainLevel,
			snowLevel,
			cloudsAlpha,
			windSpeed,
			windStrength,
			windDirection,
			current.deepOceanScaler,
			tostring(forceFootsteps),
			tostring(forceVehicleTrails)))
	end
	return true
end

function Volia.World.Weather.setPresentationOverride(owner, weatherType)
	if type(owner) ~= 'string' or owner == ''
		or type(weatherType) ~= 'string'
		or Volia.World.Weather.SupportedTypes[weatherType] ~= true then
		Volia.Logger.error('Некоректні параметри локального режиму погоди інтерфейсу.')
		return false
	end
	if presentationOverride ~= nil
		and presentationOverride.owner == owner
		and presentationOverride.weatherType == weatherType then
		return true
	end
	presentationOverride = { owner = owner, weatherType = weatherType }
	lastLoggedProfile = nil
	Volia.Logger.debug(('Увімкнено локальну погоду %s для екрана %s.'):format(weatherType, owner))
	applyWeather(GlobalState[stateKey], true)
	return true
end

function Volia.World.Weather.clearPresentationOverride(owner)
	if presentationOverride == nil or presentationOverride.owner ~= owner then return false end
	presentationOverride = nil
	currentWeatherType = nil
	lastLoggedProfile = nil
	Volia.Logger.debug(('Вимкнено локальну погоду екрана %s.'):format(owner))
	applyWeather(GlobalState[stateKey], true)
	return true
end

AddStateBagChangeHandler(stateKey, 'global', function(_, _, current)
	applyWeather(current)
end)

CreateThread(function()
	applyWeather(GlobalState[stateKey])
	while true do
		if presentationOverride ~= nil then
			applyWeather(GlobalState[stateKey], true)
		end
		Wait(presentationOverride ~= nil and 1000 or 5000)
	end
end)
