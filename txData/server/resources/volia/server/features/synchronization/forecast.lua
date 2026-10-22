local weather = Volia.World.Weather
local stateKey = weather.ForecastStateKey

local function isFiniteNumber(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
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
	if type(forecast) ~= 'table' or type(forecast.days) ~= 'table' or #forecast.days == 0 then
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

Volia.ServiceClient.Core.Synchronization.register({
	eventType = weather.ForecastUpdatedEventType,
	payloadField = 'forecast',
	operation = 'server.weather.forecast',
	path = '/api/fivem/server/weather/forecast',
	errorCode = 'invalid_weather_forecast',
	description = 'прогноз погоди',
	apply = function(value)
		if not isValidForecast(value) then
			return false, 'Некоректний стан погоди.'
		end
		publishForecast(value)
		return true
	end,
})
