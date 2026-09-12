Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment
local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events

local WorldWeather = Volia.WorldWeather or {}
Volia.WorldWeather = WorldWeather

local weatherChannel = 'weather'
local weatherUpdatedEvent = 'weather.current.updated'
local forecastUpdatedEvent = 'weather.forecast.updated'
local currentWeatherPath = '/api/fivem/server/weather/current'
local forecastPath = '/api/fivem/server/weather/forecast'
local profileRequestInProgress = false
local lastProfileRequestErrorKey
local forecastRequestInProgress = false
local lastForecastRequestErrorKey
local latestForecast
local startupRetryDelayMilliseconds = 5000

local halloweenEnabled = GetConvarBool('World__Halloween__Enabled', true)
local halloweenPeriodStart = GetConvar('World__Halloween__PeriodStart', '10-30')
local halloweenPeriodEnd = GetConvar('World__Halloween__PeriodEnd', '11-02')
local halloweenNightStartHour = tonumber(
	GetConvar('World__Halloween__NightStartHour', '18')) or 18
local halloweenNightEndHour = tonumber(
	GetConvar('World__Halloween__NightEndHour', '6')) or 6
local halloweenNightOnly = GetConvarBool('World__Halloween__NightOnly', true)
local christmasEnabled = GetConvarBool('World__Christmas__Enabled', true)
local christmasPeriodStart = GetConvar('World__Christmas__PeriodStart', '12-24')
local christmasPeriodEnd = GetConvar('World__Christmas__PeriodEnd', '01-02')
local christmasNightStartHour = tonumber(
	GetConvar('World__Christmas__NightStartHour', '18')) or 18
local christmasNightEndHour = tonumber(
	GetConvar('World__Christmas__NightEndHour', '6')) or 6
local christmasNightOnly = GetConvarBool('World__Christmas__NightOnly', false)

local profileSignatureFields = {
	'location',
	'condition',
	'weatherType',
	'precipitationType',
	'sourceConditionCode',
	'rainLevel',
	'groundSnowEnabled',
	'cloudCover',
	'visibilityKilometers',
	'windSpeed',
	'windSpeedKilometersPerHour',
	'windDirectionDegrees',
	'windGustKilometersPerHour',
	'temperatureCelsius',
	'feelsLikeCelsius',
	'humidityPercentage',
	'pressureMillibars',
	'dewPointCelsius',
	'heatIndexCelsius',
	'windChillCelsius',
	'uvIndex',
	'precipitationMillimeters',
	'fogLevel',
}

local function getProfileSignature(profile)
	local values = {}

	for _, field in ipairs(profileSignatureFields) do
		values[#values + 1] = tostring(profile[field])
	end

	return table.concat(values, '|')
end

local function cloneProfile(profile)
	local clone = {}

	for key, value in pairs(profile) do
		clone[key] = value
	end

	return clone
end

---@param value string
---@return integer|nil, integer|nil
local function parseMonthDay(value)
	local monthText, dayText = tostring(value):match('^(%d%d?)%-(%d%d?)$')
	local month = tonumber(monthText)
	local day = tonumber(dayText)

	if month == nil or day == nil or month < 1 or month > 12 or day < 1 or day > 31 then
		return nil, nil
	end

	return math.floor(month), math.floor(day)
end

local parsedHalloweenStartMonth, parsedHalloweenStartDay = parseMonthDay(halloweenPeriodStart)
local halloweenStartMonth = parsedHalloweenStartMonth or 10
local halloweenStartDay = parsedHalloweenStartDay or 30

local parsedHalloweenEndMonth, parsedHalloweenEndDay = parseMonthDay(halloweenPeriodEnd)
local halloweenEndMonth = parsedHalloweenEndMonth or 11
local halloweenEndDay = parsedHalloweenEndDay or 2

local parsedChristmasStartMonth, parsedChristmasStartDay = parseMonthDay(christmasPeriodStart)
local christmasStartMonth = parsedChristmasStartMonth or 12
local christmasStartDay = parsedChristmasStartDay or 24

local parsedChristmasEndMonth, parsedChristmasEndDay = parseMonthDay(christmasPeriodEnd)
local christmasEndMonth = parsedChristmasEndMonth or 1
local christmasEndDay = parsedChristmasEndDay or 2

halloweenNightStartHour = math.max(0, math.min(23, math.floor(halloweenNightStartHour)))
halloweenNightEndHour = math.max(0, math.min(23, math.floor(halloweenNightEndHour)))
christmasNightStartHour = math.max(0, math.min(23, math.floor(christmasNightStartHour)))
christmasNightEndHour = math.max(0, math.min(23, math.floor(christmasNightEndHour)))

---@param currentTime { year: integer, month: integer, day: integer, hour: integer }
---@param enabled boolean
---@param periodStartMonth integer
---@param periodStartDay integer
---@param periodEndMonth integer
---@param periodEndDay integer
---@param nightStartHour integer
---@param nightEndHour integer
---@param nightOnly boolean
---@return boolean
local function isSeasonalPeriodActive(
	currentTime,
	enabled,
	periodStartMonth,
	periodStartDay,
	periodEndMonth,
	periodEndDay,
	nightStartHour,
	nightEndHour,
	nightOnly)
	if not enabled or type(currentTime) ~= 'table' then
		return false
	end

	local currentTimestamp = os.time(currentTime)
	local function isActiveForStartYear(startYear)
		local endYear = startYear
		if periodEndMonth < periodStartMonth
			or (periodEndMonth == periodStartMonth and periodEndDay <= periodStartDay) then
			endYear = endYear + 1
		end

		local seasonStartTimestamp = os.time({
			year = startYear,
			month = periodStartMonth,
			day = periodStartDay,
			hour = nightStartHour,
			min = 0,
			sec = 0,
		})
		local seasonEndTimestamp = os.time({
			year = endYear,
			month = periodEndMonth,
			day = periodEndDay,
			hour = nightEndHour,
			min = 0,
			sec = 0,
		})

		if currentTimestamp < seasonStartTimestamp or currentTimestamp >= seasonEndTimestamp then
			return false
		end

		if not nightOnly then
			return true
		end

		local hour = tonumber(currentTime.hour) or 0

		if nightStartHour > nightEndHour then
			return hour >= nightStartHour or hour < nightEndHour
		end

		return hour >= nightStartHour and hour < nightEndHour
	end

	return isActiveForStartYear(currentTime.year)
		or isActiveForStartYear(currentTime.year - 1)
end

---@param currentTime { year: integer, month: integer, day: integer, hour: integer }
---@return boolean
local function isHalloweenActive(currentTime)
	return isSeasonalPeriodActive(
		currentTime,
		halloweenEnabled,
		halloweenStartMonth,
		halloweenStartDay,
		halloweenEndMonth,
		halloweenEndDay,
		halloweenNightStartHour,
		halloweenNightEndHour,
		halloweenNightOnly)
end

---@param currentTime { year: integer, month: integer, day: integer, hour: integer }
---@return boolean
local function isChristmasActive(currentTime)
	return isSeasonalPeriodActive(
		currentTime,
		christmasEnabled,
		christmasStartMonth,
		christmasStartDay,
		christmasEndMonth,
		christmasEndDay,
		christmasNightStartHour,
		christmasNightEndHour,
		christmasNightOnly)
end

---@param profile table
---@return string
local function getHalloweenWeatherType(profile)
	local precipitationType = tostring(profile.precipitationType or '')
	local rainLevel = tonumber(profile.rainLevel) or 0

	if precipitationType == 'snow'
		or precipitationType == 'sleet'
		or profile.groundSnowEnabled == true then
		return 'SNOW_HALLOWEEN'
	end

	if precipitationType == 'rain'
		or precipitationType == 'freezing_rain'
		or precipitationType == 'thunderstorm'
		or rainLevel > 0.01 then
		return 'RAIN_HALLOWEEN'
	end

	return 'HALLOWEEN'
end

---@param profile table
---@return table
local function createChristmasProfile(profile)
	local effectiveProfile = cloneProfile(profile)
	effectiveProfile.sourceWeatherType = profile.weatherType
	effectiveProfile.sourcePrecipitationType = profile.precipitationType
	effectiveProfile.seasonalOverride = 'christmas'
	effectiveProfile.weatherType = 'XMAS'
	effectiveProfile.precipitationType = 'snow'
	effectiveProfile.rainLevel = 0
	effectiveProfile.groundSnowEnabled = true

	return effectiveProfile
end

---@param profile table
---@return table, string|nil
local function createEffectiveProfile(profile)
	local currentTime = os.date('*t')
	if isChristmasActive(currentTime) then
		return createChristmasProfile(profile), 'christmas'
	end

	if not isHalloweenActive(currentTime) then
		return profile, nil
	end

	local effectiveProfile = cloneProfile(profile)
	effectiveProfile.sourceWeatherType = profile.weatherType
	effectiveProfile.seasonalOverride = 'halloween'
	effectiveProfile.weatherType = getHalloweenWeatherType(profile)

	return effectiveProfile, 'halloween'
end

---@param profile table
---@return string
local function getEffectiveProfileSignature(profile)
	return getProfileSignature(profile)
		.. '|seasonalOverride=' .. tostring(profile.seasonalOverride)
end

-- Початковий профіль застосовується одразу після запуску ресурсу,
-- тому гравець не залишиться з погодою, яку встановив попередній ресурс.
local realProfile = {
	location = 'default',
	condition = 'clear',
	weatherType = 'EXTRASUNNY',
	precipitationType = 'none',
	sourceConditionCode = 1000,
	rainLevel = 0,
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
local currentProfileSignature = getProfileSignature(realProfile)
local effectiveProfile, isSeasonalOverrideActive = createEffectiveProfile(realProfile)
local effectiveProfileSignature = getEffectiveProfileSignature(effectiveProfile)

local supportedWeatherTypes = {
	CLEAR = true,
	EXTRASUNNY = true,
	CLOUDS = true,
	OVERCAST = true,
	RAIN = true,
	THUNDER = true,
	SMOG = true,
	FOGGY = true,
	SNOW = true,
	SNOWLIGHT = true,
	BLIZZARD = true,
	XMAS = true,
	HALLOWEEN = true,
	RAIN_HALLOWEEN = true,
	SNOW_HALLOWEEN = true,
}

---@param profile table|nil
---@return boolean
local function isValidProfile(profile)
	return type(profile) == 'table'
		and type(profile.weatherType) == 'string'
		and supportedWeatherTypes[profile.weatherType] == true
end

---@param profile table|nil
---@return boolean
function WorldWeather.setCurrent(profile)
	if not isValidProfile(profile) then
		return false
	end

	---@cast profile table

	local profileSignature = getProfileSignature(profile)
	if currentProfileSignature ~= profileSignature then
		realProfile = profile
		currentProfileSignature = profileSignature
	end

	local nextEffectiveProfile, nextSeasonalOverrideActive = createEffectiveProfile(realProfile)
	local nextEffectiveProfileSignature = getEffectiveProfileSignature(nextEffectiveProfile)
	if effectiveProfileSignature == nextEffectiveProfileSignature then
		return true
	end

	effectiveProfile = nextEffectiveProfile
	effectiveProfileSignature = nextEffectiveProfileSignature

	if isSeasonalOverrideActive ~= nextSeasonalOverrideActive then
		isSeasonalOverrideActive = nextSeasonalOverrideActive
		local seasonalProfileMessage = 'вимкнено'
		if nextSeasonalOverrideActive ~= nil then
			seasonalProfileMessage = nextSeasonalOverrideActive .. ' увімкнено'
		end

		Volia.Logger.info(
			('Сезонний профіль %s.'):format(
			seasonalProfileMessage))
	end

	DimensionEnvironment.syncChannelAll(weatherChannel)

	return true
end

DimensionEnvironment.registerChannel(weatherChannel, function()
	return effectiveProfile
end)

-- Перевіряємо межі сезонного вікна окремо від API-синхронізації. Це гарантує,
-- що режим перемкнеться навіть тоді, коли реальна погода протягом хвилини не змінилася.
CreateThread(function()
	while true do
		Wait(30000)
		WorldWeather.setCurrent(realProfile)
	end
end)

local function handleWeatherUpdated(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	---@type table|nil
	local profile = type(payload) == 'table' and (payload.current or payload.profile) or nil

	if not WorldWeather.setCurrent(profile) then
		Volia.Logger.error('Сервіс повернув некоректний погодний профіль.')
		done(ServiceClient.Core.Errors.create(
			'invalid_weather_profile',
			'Сервіс повернув некоректний погодний профіль.',
			nil,
			nil))
		return
	end

	---@cast profile table

	Volia.Logger.info(
		('Отримано подію зміни погоди [%s], профіль: %s'):format(
			tostring(type(event) == 'table' and event.id or 'невідомо'),
			tostring(profile.weatherType)))

	done(nil)
end

Events.register(weatherUpdatedEvent, handleWeatherUpdated)

Events.register(forecastUpdatedEvent, function(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	local forecast = type(payload) == 'table' and payload.forecast or nil

	if type(forecast) ~= 'table' or type(forecast.days) ~= 'table' then
		Volia.Logger.error('Сервіс повернув некоректний прогноз погоди.')
		done(ServiceClient.Core.Errors.create(
			'invalid_weather_forecast',
			'Сервіс повернув некоректний прогноз погоди.',
			nil,
			nil))
		return
	end

	latestForecast = forecast
	Volia.Logger.info(
		('Отримано подію оновлення прогнозу погоди [%s], днів: %s'):format(
			tostring(type(event) == 'table' and event.id or 'невідомо'),
			tostring(#forecast.days)))

	done(nil)
end)

---@return table|nil
function WorldWeather.getForecast()
	return latestForecast
end

local function loadCurrentProfile()
	if profileRequestInProgress then
		return
	end

	profileRequestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.weather.current',
		path = currentWeatherPath,
		method = 'GET',
	}, function(response, error)
		profileRequestInProgress = false
		if error == nil and not WorldWeather.setCurrent(response) then
			error = ServiceClient.Core.Errors.create(
				'invalid_weather_profile', 'Сервіс повернув некоректний погодний профіль.', nil, nil)
		end

		if error ~= nil then
			local errorKey = ('%s:%s'):format(
				tostring(error.code),
				ServiceClient.Core.Errors.describe(error))
			if errorKey ~= lastProfileRequestErrorKey then
				lastProfileRequestErrorKey = errorKey
				Volia.Logger.warn(
					('Не вдалося отримати актуальну погоду [%s]: %s'):format(
						tostring(error.code),
						ServiceClient.Core.Errors.describe(error)))
			end
			SetTimeout(startupRetryDelayMilliseconds, loadCurrentProfile)
			return
		end

		lastProfileRequestErrorKey = nil
	end)
end

local function loadForecast()
	if forecastRequestInProgress then
		return
	end

	forecastRequestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.weather.forecast',
		path = forecastPath,
		method = 'GET',
	}, function(response, error)
		forecastRequestInProgress = false
		if error == nil and (type(response) ~= 'table' or type(response.days) ~= 'table') then
			error = ServiceClient.Core.Errors.create(
				'invalid_weather_forecast', 'Сервіс повернув некоректний прогноз погоди.', nil, nil)
		end

		if error ~= nil then
			local errorKey = ('%s:%s'):format(
				tostring(error.code),
				ServiceClient.Core.Errors.describe(error))
			if errorKey ~= lastForecastRequestErrorKey then
				lastForecastRequestErrorKey = errorKey
				Volia.Logger.warn(
					('Не вдалося отримати прогноз погоди [%s]: %s'):format(
						tostring(error.code),
						ServiceClient.Core.Errors.describe(error)))
			end
			SetTimeout(startupRetryDelayMilliseconds, loadForecast)
			return
		end

		lastForecastRequestErrorKey = nil

		latestForecast = response
	end)
end

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	CreateThread(function()
		-- Синхронізуємо стартову погоду в усіх уже підключених гравців.
		Wait(0)
		DimensionEnvironment.syncChannelAll(weatherChannel)

		Wait(1000)
		loadCurrentProfile()
		loadForecast()
	end)
end)
