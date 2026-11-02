local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local Runner = Events.Runner or {}
local running = false
local generation = 0
local cancelWait
local hasBeenReady = false
local lastPollFailureKey = nil

local function getErrorKey(error)
	if error == nil then
		return nil
	end

	return ('%s:%s'):format(tostring(error.code), ServiceClient.Core.Errors.describe(error))
end

local function logPollFailure(error)
	local errorKey = getErrorKey(error)

	if errorKey == lastPollFailureKey then
		return
	end

	lastPollFailureKey = errorKey
	Volia.Logger.error(
		('Не вдалося опитати сервіс подій [%s]: %s'):format(
			tostring(error.code),
			ServiceClient.Core.Errors.describe(error)))
end

---@param request function(callback: fun(response: any|nil, error: ServiceError|nil))
---@param timeoutMilliseconds number
---@return any|nil response
---@return ServiceError|nil error
local function await(request, timeoutMilliseconds)
	local pending=promise.new()
	local completed=false
	local timeout
	local finish
	finish=function(response,error)
		if completed then return end
		completed=true
		if timeout then ClearTimeout(timeout) end
		if cancelWait==finish then cancelWait=nil end
		pending:resolve({response=response,error=error})
	end
	cancelWait=finish
	timeout=SetTimeout(timeoutMilliseconds,function()
		finish(nil,ServiceClient.Core.Errors.create('request_timeout','Час очікування відповіді від сервісу вичерпано.',nil,nil))
	end)
	local ok,failure=pcall(request,finish)
	if not ok then finish(nil,ServiceClient.Core.Errors.create('request_failed',tostring(failure),nil,nil)) end
	local result=Citizen.Await(pending)
	return result.response,result.error
end
local function current(version) return running and generation==version end

---@param event Event
---@return ServiceError|nil
local function process(event,version)
	local dispatchError
	local requestTimeoutMilliseconds = ServiceClient.Core.Config.requestTimeoutMilliseconds

	local _, error = await(function(done)
		Events.dispatch(event, function(resultError)
			dispatchError = resultError
			done(nil, resultError)
		end)
	end, requestTimeoutMilliseconds)

	if not current(version) then return end
	if error ~= nil then
		return error
	end

	if dispatchError ~= nil then
		return dispatchError
	end

	local _, acknowledgeError = await(function(done)
		Events.acknowledge(event.id, function(result, resultError)
			done(result, resultError)
		end)
	end, requestTimeoutMilliseconds)

	return acknowledgeError
end

local function run()
	if running then
		return
	end

	running = true
	generation=generation+1
	local version=generation
	Volia.Logger.info('Запущено обробник сервісних подій')

	CreateThread(function()
		local config = ServiceClient.Core.Config
		local retryDelay = config.eventsPollRetryDelayMilliseconds
		Wait(config.eventsStartupDelayMilliseconds)

		while current(version) do
			config = ServiceClient.Core.Config
			local response, error = await(function(done)
				Events.poll({
					take = config.eventsPollTake,
					leaseSeconds = config.eventsPollLeaseSeconds,
				}, function(result, resultError)
					done(result, resultError)
				end)
			end, config.requestTimeoutMilliseconds)

			if not current(version) then return end
			if error ~= nil then
				logPollFailure(error)
				Wait(retryDelay)
				retryDelay = math.max(config.eventsPollRetryDelayMilliseconds, math.min(retryDelay * 2, 30000))
			else
				retryDelay = config.eventsPollRetryDelayMilliseconds
				if not hasBeenReady then
					Volia.Logger.debug('Сервісні події доступні')
				elseif lastPollFailureKey ~= nil then
					Volia.Logger.info("З'єднання із сервісом подій відновлено")
				end

				lastPollFailureKey = nil
				hasBeenReady = true

				for _, event in ipairs(response and response.events or {}) do
					if not current(version) then return end
					local eventError = process(event,version)
					if not current(version) then return end

					if eventError ~= nil then
						Volia.Logger.error(
							('Не вдалося обробити сервісну подію "%s" [%s]: %s'):format(
								tostring(event.type),
								tostring(eventError.code),
								tostring(eventError.message)))
					end
				end

				Wait(config.eventsPollIntervalMilliseconds)
			end
		end
	end)
end

function Runner.isRunning()
	return running
end

function Runner.start()
	if running then return end
	hasBeenReady = false
	lastPollFailureKey = nil
	run()
end

function Runner.stop()
	if not running then
		return
	end

	running = false
	generation=generation+1
	if cancelWait then cancelWait(nil,nil) end
	hasBeenReady = false
	lastPollFailureKey = nil
end

Events.Runner = Runner

local currentResourceName = GetCurrentResourceName()

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= currentResourceName then
		return
	end

	Runner.start()
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= currentResourceName then
		return
	end

	Runner.stop()
end)
