Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment
local PlayerReady = Volia.Player.Ready
local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events

local WorldWeather = Volia.WorldWeather or {}
Volia.WorldWeather = WorldWeather

local weatherChannel = 'weather'
local weatherUpdatedEvent = 'weather.profile.updated'
local currentWeatherPath = '/api/fivem/server/weather/current'
local profileRequestInProgress = false
local lastProfileRequestErrorKey

local profileSignatureFields = {
	'location',
	'condition',
	'weatherType',
	'precipitationType',
	'sourceConditionCode',
	'rainLevel',
	'snowLevel',
	'snowfallLevel',
	'groundSnowLevel',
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

-- Початковий профіль застосовується одразу після запуску ресурсу,
-- тому гравець не залишиться з погодою, яку встановив попередній ресурс.
local currentProfile = {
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
local currentProfileSignature = getProfileSignature(currentProfile)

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
	if currentProfileSignature == profileSignature then
		return true
	end

	currentProfile = profile
	currentProfileSignature = profileSignature
	DimensionEnvironment.syncChannelAll(weatherChannel)

	return true
end

DimensionEnvironment.registerChannel(weatherChannel, function()
	return currentProfile
end)

Events.register(weatherUpdatedEvent, function(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	---@type table|nil
	local profile = type(payload) == 'table' and payload.profile or nil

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
end)

PlayerReady.onReady(function(playerSource)
	DimensionEnvironment.syncPlayer(playerSource)
end)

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

		if error ~= nil then
			local errorKey = ('%s:%s'):format(
				tostring(error.code),
				tostring(error.message))
			if errorKey ~= lastProfileRequestErrorKey then
				lastProfileRequestErrorKey = errorKey
				Volia.Logger.warn(
					('Не вдалося отримати актуальну погоду [%s]: %s'):format(
						tostring(error.code),
						tostring(error.message)))
			end
			return
		end

		lastProfileRequestErrorKey = nil

		if response ~= nil then
			if not WorldWeather.setCurrent(response) then
				Volia.Logger.error('Сервіс повернув некоректний погодний профіль.')
			end
		end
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
	end)
end)
