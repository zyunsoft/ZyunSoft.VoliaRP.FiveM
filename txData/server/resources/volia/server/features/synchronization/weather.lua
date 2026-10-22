local weather = Volia.World.Weather
local stateKey = weather.StateKey

local function isFiniteNumber(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

local function isValidCurrent(current)
	return type(current) == 'table'
		and type(current.weatherType) == 'string'
		and weather.SupportedTypes[current.weatherType] == true
		and isFiniteNumber(current.rainLevel)
		and current.rainLevel >= 0
		and current.rainLevel <= 1
		and isFiniteNumber(current.snowLevel)
		and current.snowLevel >= 0
		and current.snowLevel <= 1
		and isFiniteNumber(current.cloudsAlpha)
		and current.cloudsAlpha >= 0
		and current.cloudsAlpha <= 1
		and isFiniteNumber(current.windStrength)
		and current.windStrength >= 0
		and current.windStrength <= 1
		and isFiniteNumber(current.windSpeedMetersPerSecond)
		and current.windSpeedMetersPerSecond >= 0
		and current.windSpeedMetersPerSecond <= 12
		and isFiniteNumber(current.windDirectionRadians)
		and current.windDirectionRadians >= 0
		and current.windDirectionRadians <= math.pi * 2
		and isFiniteNumber(current.deepOceanScaler)
		and current.deepOceanScaler >= 1
		and current.deepOceanScaler <= 2.5
		and type(current.forcePedFootstepsTracks) == 'boolean'
		and type(current.forceVehicleTrails) == 'boolean'
		and isFiniteNumber(current.temperatureCelsius)
		and isFiniteNumber(current.feelsLikeCelsius)
end

local function publishCurrent(current)
	GlobalState[stateKey] = current
end

Volia.ServiceClient.Core.Synchronization.register({
	eventType = weather.CurrentUpdatedEventType,
	payloadField = 'current',
	operation = 'server.weather.current',
	path = '/api/fivem/server/weather/current',
	errorCode = 'invalid_weather_profile',
	description = 'поточну погоду',
	apply = function(value)
		if not isValidCurrent(value) then
			return false, 'Некоректний стан погоди.'
		end
		publishCurrent(value)
		return true
	end,
})
