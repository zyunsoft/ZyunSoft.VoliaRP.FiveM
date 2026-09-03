local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local Health = Events.Health or {}

local state = {
	started = false,
	lastSuccessfulPollAt = nil,
	lastPollError = nil,
	lastProcessingError = nil,
}

---@class EventsHealthStatus
---@field state 'stopped'|'starting'|'ready'|'degraded'
---@field healthy boolean
---@field lastSuccessfulPollAt number|nil
---@field lastError ServiceError|nil
---@field lastPollError ServiceError|nil
---@field lastProcessingError ServiceError|nil

---@return EventsHealthStatus
local function snapshot()
	local config = ServiceClient.Core.Config
	local currentTime = GetGameTimer()
	local healthState = 'stopped'
	local healthy = false

	if state.started == true then
		healthState = 'starting'

		if state.lastSuccessfulPollAt ~= nil then
			local elapsed = currentTime - state.lastSuccessfulPollAt
			healthy = currentTime >= state.lastSuccessfulPollAt
				and elapsed <= config.eventsHealthTimeoutMilliseconds
				and state.lastPollError == nil
			healthState = healthy and 'ready' or 'degraded'
		end
	end

	return {
		state = healthState,
		healthy = healthy,
		lastSuccessfulPollAt = state.lastSuccessfulPollAt,
		lastError = state.lastPollError or state.lastProcessingError,
		lastPollError = state.lastPollError,
		lastProcessingError = state.lastProcessingError,
	}
end

---@return EventsHealthStatus
function Events.status()
	return snapshot()
end

---@param callback fun(response: EventsHealthStatus|nil, error: ServiceError|nil)|nil
function Events.check(callback)
	local status = snapshot()

	if status.healthy then
		if callback ~= nil then
			callback(status, nil)
		end

		return status
	end

	local error = ServiceClient.Core.Errors.create(
		'events_unavailable',
		'Механізм обробки подій сервісу недоступний.',
		nil,
		{
			status = status,
		})

	if callback ~= nil then
		callback(nil, error)
	end

	return nil, error
end

function Health.markStarted()
	state.started = true
end

function Health.markStopped()
	state.started = false
	state.lastSuccessfulPollAt = nil
	state.lastPollError = nil
	state.lastProcessingError = nil
end

---@param error ServiceError
function Health.markPollFailure(error)
	state.lastPollError = error
end

---@param error ServiceError
function Health.markProcessingFailure(error)
	state.lastProcessingError = error
end

function Health.markPollSuccess()
	state.lastSuccessfulPollAt = GetGameTimer()
	state.lastPollError = nil
	state.lastProcessingError = nil
end

Events.Health = Health
