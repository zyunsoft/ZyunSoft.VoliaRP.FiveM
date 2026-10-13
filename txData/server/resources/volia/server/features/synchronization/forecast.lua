local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local weather = Volia.World.Weather
local stateKey = weather.ForecastStateKey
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

local function isValidDay(day)
	return type(day) == 'table'
		and type(day.date) == 'string'
		and day.date:match('^%d%d%d%d%-%d%d%-%d%d$') ~= nil
		and type(day.weatherType) == 'string'
		and weather.SupportedTypes[day.weatherType] == true
		and isFiniteNumber(day.minimumTemperatureCelsius)
		and isFiniteNumber(day.maximumTemperatureCelsius)
		and day.minimumTemperatureCelsius <= day.maximumTemperatureCelsius
end

local function isValidForecast(forecast)
	if type(forecast) ~= 'table'
		or type(forecast.days) ~= 'table'
		or #forecast.days == 0 then
		return false
	end

	for _, day in ipairs(forecast.days) do
		if not isValidDay(day) then
			return false
		end
	end

	return true
end

local function publishForecast(forecast)
	GlobalState[stateKey] = forecast
end

local function handleForecastUpdated(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	local forecast = type(payload) == 'table' and payload.forecast or nil

	if not isValidForecast(forecast) then
		done(ServiceClient.Core.Errors.create(
			'invalid_weather_forecast',
			'Сервіс повернув некоректний прогноз погоди.',
			nil,
			nil))
		return
	end

	hasReceivedUpdateEvent = true
	publishForecast(forecast)
	done(nil)
end

Events.register(weather.ForecastUpdatedEventType, handleForecastUpdated)

local requestInitialForecast

local function scheduleInitialRetry()
	SetTimeout(initialRetryDelayMilliseconds, requestInitialForecast)
end

requestInitialForecast = function()
	if initialRequestInProgress then
		return
	end

	initialRequestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.weather.forecast',
		path = '/api/fivem/server/weather/forecast',
		method = 'GET',
	}, function(response, error)
		initialRequestInProgress = false
		if hasReceivedUpdateEvent then
			return
		end

		if error ~= nil or not isValidForecast(response) then
			local failureKey = error ~= nil
				and ('%s:%s'):format(tostring(error.code), tostring(error.message))
				or 'invalid_response'

			if failureKey ~= lastInitialRequestFailure then
				lastInitialRequestFailure = failureKey
				local message = error ~= nil
					and tostring(error.message)
					or 'сервіс повернув некоректний прогноз погоди'
				Volia.Logger.error(('Не вдалося отримати прогноз погоди: %s'):format(message))
			end

			scheduleInitialRetry()
			return
		end

		lastInitialRequestFailure = nil
		if not hasReceivedUpdateEvent then
			publishForecast(response)
		end
	end)
end

CreateThread(function()
	Wait(1000)
	requestInitialForecast()
end)
