local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local weather = Volia.World.Weather
local stateKey = weather.StateKey
local weatherTypes = {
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
local initialRequestInProgress = false
local hasReceivedUpdateEvent = false
local lastInitialRequestFailure = nil
local initialRetryDelayMilliseconds = 5000

local function isFiniteNumber(value)
	return type(value) == 'number'
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
end

local function isValidCurrent(current)
	return type(current) == 'table'
		and type(current.weatherType) == 'string'
		and weatherTypes[current.weatherType] == true
		and isFiniteNumber(current.rainLevel)
		and current.rainLevel >= 0 and current.rainLevel <= 1
		and isFiniteNumber(current.snowLevel)
		and current.snowLevel >= 0 and current.snowLevel <= 1
		and isFiniteNumber(current.cloudsAlpha)
		and current.cloudsAlpha >= 0 and current.cloudsAlpha <= 1
		and isFiniteNumber(current.windStrength)
		and current.windStrength >= 0 and current.windStrength <= 1
		and isFiniteNumber(current.windSpeedMetersPerSecond)
		and current.windSpeedMetersPerSecond >= 0 and current.windSpeedMetersPerSecond <= 12
		and isFiniteNumber(current.windDirectionRadians)
		and current.windDirectionRadians >= 0
		and current.windDirectionRadians <= math.pi * 2
		and isFiniteNumber(current.deepOceanScaler)
		and current.deepOceanScaler >= 1 and current.deepOceanScaler <= 2.5
		and type(current.forcePedFootstepsTracks) == 'boolean'
		and type(current.forceVehicleTrails) == 'boolean'
		and isFiniteNumber(current.temperatureCelsius)
		and isFiniteNumber(current.feelsLikeCelsius)
end

local function publishCurrent(current)
	GlobalState[stateKey] = current
end

local function handleCurrentUpdated(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	local current = type(payload) == 'table' and payload.current or nil

	if not isValidCurrent(current) then
		done(ServiceClient.Core.Errors.create(
			'invalid_weather_profile',
			'Сервіс повернув некоректний погодний профіль.',
			nil,
			nil))
		return
	end

	hasReceivedUpdateEvent = true
	publishCurrent(current)
	done(nil)
end

Events.register(weather.CurrentUpdatedEventType, handleCurrentUpdated)

local requestInitialCurrent

local function scheduleInitialRetry()
	SetTimeout(initialRetryDelayMilliseconds, requestInitialCurrent)
end

requestInitialCurrent = function()
	if initialRequestInProgress then
		return
	end

	initialRequestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.weather.current',
		path = '/api/fivem/server/weather/current',
		method = 'GET',
	}, function(response, error)
		initialRequestInProgress = false
		if hasReceivedUpdateEvent then
			return
		end

		if error ~= nil or not isValidCurrent(response) then
			local failureKey = error ~= nil
				and ('%s:%s'):format(tostring(error.code), tostring(error.message))
				or 'invalid_response'

			if failureKey ~= lastInitialRequestFailure then
				lastInitialRequestFailure = failureKey
				local message = error ~= nil
					and tostring(error.message)
					or 'сервіс повернув некоректний погодний профіль'
				Volia.Logger.error(('Не вдалося отримати поточну погоду: %s'):format(message))
			end

			scheduleInitialRetry()
			return
		end

		lastInitialRequestFailure = nil
		if not hasReceivedUpdateEvent then
			publishCurrent(response)
		end
	end)
end

CreateThread(function()
	Wait(1000)
	requestInitialCurrent()
end)
