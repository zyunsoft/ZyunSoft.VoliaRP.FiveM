local ServiceClient = Volia.ServiceClient
local stateKey = Volia.World.Time.StateKey
local synchronizationIntervalMilliseconds = 60000
local retryDelayMilliseconds = 5000
local requestInProgress = false
local lastFailure = nil
local retryDelay = retryDelayMilliseconds

local function isValidTime(response)
	return type(response) == 'table'
		and type(response.unixTimeMilliseconds) == 'number'
		and response.unixTimeMilliseconds > 0
		and type(response.utcOffsetMinutes) == 'number'
		and response.utcOffsetMinutes >= -840 and response.utcOffsetMinutes <= 840
		and type(response.year) == 'number'
		and response.year >= 1
		and type(response.month) == 'number'
		and response.month >= 1 and response.month <= 12
		and type(response.day) == 'number'
		and response.day >= 1 and response.day <= 31
		and type(response.hour) == 'number'
		and response.hour >= 0 and response.hour <= 23
		and type(response.minute) == 'number'
		and response.minute >= 0 and response.minute <= 59
		and type(response.second) == 'number'
		and response.second >= 0 and response.second <= 59
		and type(response.millisecond) == 'number'
		and response.millisecond >= 0 and response.millisecond <= 999
end

local synchronize

local function scheduleNext(delayMilliseconds)
	SetTimeout(delayMilliseconds, synchronize)
end

synchronize = function()
	if requestInProgress then
		return
	end

	requestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.time.get',
		path = '/api/fivem/server/time',
		method = 'GET',
	}, function(response, error)
		requestInProgress = false

		if error ~= nil or not isValidTime(response) then
			local failureKey = error ~= nil
				and ('%s:%s'):format(tostring(error.code), tostring(error.message))
				or 'invalid_response'

			if failureKey ~= lastFailure then
				lastFailure = failureKey
				local message = error ~= nil
					and tostring(error.message)
					or 'сервіс повернув некоректний час'
				Volia.Logger.error(('Не вдалося синхронізувати ігровий час: %s'):format(message))
			end

			scheduleNext(retryDelay)
			retryDelay = math.min(retryDelay * 2, 30000)
			return
		end

		lastFailure = nil
		retryDelay = retryDelayMilliseconds
		GlobalState[stateKey] = {
			unixTimeMilliseconds = response.unixTimeMilliseconds,
			utcOffsetMinutes = response.utcOffsetMinutes,
			year = response.year,
			month = response.month,
			day = response.day,
			hour = response.hour,
			minute = response.minute,
			second = response.second,
			millisecond = response.millisecond,
		}
		scheduleNext(synchronizationIntervalMilliseconds)
	end)
end

CreateThread(function()
	Wait(1000)
	synchronize()
end)
