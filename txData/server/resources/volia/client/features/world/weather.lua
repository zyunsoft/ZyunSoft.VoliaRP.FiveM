Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment
local WorldWeather = Volia.WorldWeather or {}
Volia.WorldWeather = WorldWeather

local currentProfile
local currentWeatherType
local changeHandlers = {}

local initialProfile = {
	location = 'default',
	condition = 'clear',
	weatherType = 'EXTRASUNNY',
	precipitationType = 'none',
	sourceConditionCode = 1000,
	rainLevel = 0,
	snowLevel = 0,
	snowfallLevel = 0,
	groundSnowLevel = 0,
	groundSnowEnabled = false,
	cloudCover = 0,
	visibilityKilometers = 20,
	windSpeed = 0,
	windSpeedKilometersPerHour = 0,
	windDirectionDegrees = 0,
	windGustKilometersPerHour = 0,
	temperatureCelsius = 20,
	feelsLikeCelsius = 20,
	humidityPercentage = 50,
	pressureMillibars = 1013,
	dewPointCelsius = 10,
	heatIndexCelsius = 20,
	windChillCelsius = 20,
	uvIndex = 0,
	precipitationMillimeters = 0,
	fogLevel = 0,
}

local function clamp(value, minimum, maximum)
	local normalizedValue = tonumber(value)
	if normalizedValue == nil then
		return minimum
	end

	return math.max(minimum, math.min(maximum, normalizedValue))
end

local function normalizeDegrees(value)
	local normalizedValue = tonumber(value)
	if normalizedValue == nil then
		return 0
	end

	normalizedValue = normalizedValue % 360
	return normalizedValue < 0 and normalizedValue + 360 or normalizedValue
end

local snowWeatherTypes = {
	SNOW = true,
	SNOWLIGHT = true,
	BLIZZARD = true,
	XMAS = true,
	SNOW_HALLOWEEN = true,
}

local halloweenWeatherTypes = {
	HALLOWEEN = true,
	RAIN_HALLOWEEN = true,
	SNOW_HALLOWEEN = true,
}

local function publishTemperature(profile)
	local temperature = tonumber(profile.temperatureCelsius)
	local feelsLikeTemperature = tonumber(profile.feelsLikeCelsius)
	if temperature == nil
		or feelsLikeTemperature == nil
		or LocalPlayer == nil
		or LocalPlayer.state == nil then
		return
	end

	-- Це локальні native state bag-значення для HUD та інших клієнтських
	-- фіч. Вони не реплікуються на сервер і не створюють мережевого трафіку.
	LocalPlayer.state:set(
		'volia:weather:temperatureCelsius',
		temperature,
		false)
	LocalPlayer.state:set(
		'volia:weather:feelsLikeCelsius',
		feelsLikeTemperature,
		false)
end

local function getGroundSnowLevel(profile)
	local groundSnowLevel = tonumber(profile.groundSnowLevel)
	if groundSnowLevel == nil then
		groundSnowLevel = tonumber(profile.snowLevel)
	end

	return clamp(groundSnowLevel, 0, 1)
end

local function getSnowfallLevel(profile)
	local snowfallLevel = tonumber(profile.snowfallLevel)
	if snowfallLevel == nil then
		if profile.weatherType == 'SNOWLIGHT' then
			return 0.2
		end

		if profile.weatherType == 'BLIZZARD' then
			return 0.9
		end

		return snowWeatherTypes[profile.weatherType] and 0.5 or 0
	end

	return clamp(snowfallLevel, 0, 1)
end

---@param handler fun(profile: table)
---@return integer
function WorldWeather.onChange(handler)
	if type(handler) ~= 'function' then
		return 0
	end

	changeHandlers[#changeHandlers + 1] = handler
	return #changeHandlers
end

---@return table|nil
function WorldWeather.getCurrent()
	return currentProfile
end

---@return number|nil
function WorldWeather.getTemperature()
	return currentProfile and tonumber(currentProfile.temperatureCelsius) or nil
end

---@return number|nil
function WorldWeather.getFeelsLikeTemperature()
	return currentProfile and tonumber(currentProfile.feelsLikeCelsius) or nil
end

---@param profile table
local function applyProfile(profile)
	local groundSnowLevel = getGroundSnowLevel(profile)
	local snowfallLevel = getSnowfallLevel(profile)
	local windSpeed = clamp(profile.windSpeed, 0, 12)
	local windSpeedKilometersPerHour = clamp(profile.windSpeedKilometersPerHour, 0, 120)
	local hasGroundSnow = groundSnowLevel > 0.01
	local isHalloweenWeather = halloweenWeatherTypes[profile.weatherType] == true
	local useSnowOverride = not isHalloweenWeather
		and (profile.weatherType == 'XMAS'
			or profile.groundSnowEnabled == true
			or hasGroundSnow)
	-- Для покриву використовуємо саме XMAS як ефективний native-тип.
	-- BLIZZARD/SNOW без цього інколи залишають снігопад без зимового шару.
	local weatherType = useSnowOverride and 'XMAS' or profile.weatherType

	if currentWeatherType ~= weatherType then
		-- Викликаємо всі три native, щоб зміна не була перезаписана
		-- стандартним погодним циклом GTA після мережевої синхронізації.
		SetWeatherTypePersist(weatherType)
		SetWeatherTypeNow(weatherType)
		SetWeatherTypeNowPersist(weatherType)
		currentWeatherType = weatherType
	end

	if useSnowOverride then
		-- XMAS відповідає за зимовий шар світу: сніг на ґрунті й коректні
		-- зимові ефекти. SNOW/SNOWLIGHT самі по собі цього не гарантують.
		SetOverrideWeather('XMAS')
	else
		ClearOverrideWeather()
	end

	SetRainLevel(clamp(profile.rainLevel, 0, 1))
	SetSnowLevel(groundSnowLevel)
	SetCloudsAlpha(clamp(profile.cloudCover, 0, 1))
	SetWindSpeed(windSpeed)
	SetWindDirection(normalizeDegrees(profile.windDirectionDegrees))

	-- Посилюємо хвилі пропорційно фактичному вітру; native працює локально
	-- навколо гравця й не впливає на інші виміри.
	SetDeepOceanScaler(clamp(1 + windSpeedKilometersPerHour / 100, 1, 2.5))

	-- Сліди мають сенс лише за наявності снігу. При переході на іншу погоду
	-- прапорці вимикаються, щоб стан попереднього профілю не залишався.
	SetForcePedFootstepsTracks(hasGroundSnow)
	SetForceVehicleTrails(hasGroundSnow)
end

DimensionEnvironment.on('weather', function(profile)
	if type(profile) ~= 'table'
		or type(profile.weatherType) ~= 'string' then
		return
	end

	currentProfile = profile
	applyProfile(profile)
	publishTemperature(profile)

	for _, handler in ipairs(changeHandlers) do
		local success, errorMessage = pcall(handler, profile)
		if not success then
			print(
				('[WorldWeather] Не вдалося обробити зміну погоди: %s'):format(
					tostring(errorMessage)))
		end
	end
end)

-- Не залежимо від порядку старту server/client event: якщо перший snapshot
-- ще не прийшов, локальний світ залишається в передбачуваному стані.
currentProfile = initialProfile
applyProfile(initialProfile)
