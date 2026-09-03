local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local Runner = Events.Runner or {}
local running = false
local hasBeenReady = false
local kickTriggered = false
local lastPollFailureKey = nil

local function getErrorKey(error)
	if error == nil then
		return nil
	end

	return ('%s:%s'):format(tostring(error.code), tostring(error.message))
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
			tostring(error.message)))
end

local function kickPlayers()
	local players = GetPlayers()

	if #players == 0 then
		return
	end

	Volia.Logger.error(
		('Сервісні події недоступні, відключаємо гравців: %d'):format(#players))

	for _, playerSource in ipairs(players) do
		DropPlayer(playerSource, 'Сервер тимчасово недоступний. Спробуйте підключитися пізніше')
	end
end

local function kickPlayersOnce()
	if kickTriggered then
		return
	end

	kickTriggered = true
	kickPlayers()
end

local function watchHealth()
	while running do
		local config = ServiceClient.Core.Config
		local status = Events.status()
		local lastSuccessfulPollAt = status.lastSuccessfulPollAt
		local currentTime = GetGameTimer()

		if hasBeenReady
			and not kickTriggered
			and lastSuccessfulPollAt ~= nil
			and currentTime >= lastSuccessfulPollAt
			and currentTime - lastSuccessfulPollAt >= config.eventsFailureGraceMilliseconds then
			kickPlayersOnce()
		end

		Wait(1000)
	end
end

---@param request function(callback: fun(response: any|nil, error: ServiceError|nil))
---@param timeoutMilliseconds number
---@return any|nil response
---@return ServiceError|nil error
local function await(request, timeoutMilliseconds)
	local completed = false
	local response = nil
	local error = nil
	local startedAt = GetGameTimer()

	request(function(result, resultError)
		response = result
		error = resultError
		completed = true
	end)

	while not completed do
		if GetGameTimer() - startedAt >= timeoutMilliseconds then
			return nil, ServiceClient.Core.Errors.create(
				'request_timeout',
				'Час очікування відповіді від сервісу вичерпано.',
				nil,
				nil)
		end

		Wait(0)
	end

	return response, error
end

---@param event Event
---@return ServiceError|nil
local function process(event)
	local dispatchError
	local requestTimeoutMilliseconds = ServiceClient.Core.Config.requestTimeoutMilliseconds

	local _, error = await(function(done)
		Events.dispatch(event, function(resultError)
			dispatchError = resultError
			done(nil, resultError)
		end)
	end, requestTimeoutMilliseconds)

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
	Events.Health.markStarted()
	Volia.Logger.info('Запущено обробник сервісних подій')
	CreateThread(watchHealth)

	CreateThread(function()
		local config = ServiceClient.Core.Config
		Wait(config.eventsStartupDelayMilliseconds)

		while running do
			config = ServiceClient.Core.Config
			local response, error = await(function(done)
				Events.poll({
					take = config.eventsPollTake,
					leaseSeconds = config.eventsPollLeaseSeconds,
				}, function(result, resultError)
					done(result, resultError)
				end)
			end, config.requestTimeoutMilliseconds)

			if error ~= nil then
				Events.Health.markPollFailure(error)
				logPollFailure(error)
				Wait(config.eventsPollRetryDelayMilliseconds)
			else
				if not hasBeenReady then
					Volia.Logger.info('Сервісні події доступні')
				elseif lastPollFailureKey ~= nil then
					Volia.Logger.info("З'єднання із сервісом подій відновлено")
				end

				lastPollFailureKey = nil
				Events.Health.markPollSuccess()
				hasBeenReady = true
				kickTriggered = false

				for _, event in ipairs(response and response.events or {}) do
					local eventError = process(event)

					if eventError ~= nil then
						Events.Health.markProcessingFailure(eventError)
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
	run()
end

function Runner.stop()
	if not running then
		return
	end

	running = false
	Events.Health.markStopped()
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
