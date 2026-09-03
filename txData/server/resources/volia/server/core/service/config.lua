local ServiceClient = Volia.ServiceClient

local function readNumber(name, fallback)
	local value = tonumber(GetConvar(name, ''))

	if value == nil or value <= 0 then
		return fallback
	end

	return value
end

local baseAddress = GetConvar('Service__BaseAddress', '')

ServiceClient.Core.Config = {
	baseAddress = baseAddress:gsub('/+$', ''),
	accessToken = GetConvar('Service__AccessToken', ''),
	requestTimeoutMilliseconds = readNumber('Service__RequestTimeoutMilliseconds', 30000),
	playerRateLimitWindowMilliseconds = readNumber(
		'Service__PlayerRateLimitWindowMilliseconds',
		1000),
	playerRateLimitMaxRequests = readNumber('Service__PlayerRateLimitMaxRequests', 20),
	serviceEventsPollIntervalMilliseconds = readNumber(
		'Service__EventsPollIntervalMilliseconds',
		1000),
	serviceEventsPollRetryDelayMilliseconds = readNumber(
		'Service__EventsPollRetryDelayMilliseconds',
		5000),
	serviceEventsPollTake = readNumber('Service__EventsPollTake', 50),
	serviceEventsPollLeaseSeconds = readNumber('Service__EventsPollLeaseSeconds', 30),
	serviceEventsHealthTimeoutMilliseconds = readNumber(
		'Service__EventsHealthTimeoutMilliseconds',
		10000),
	serviceEventsFailureGraceMilliseconds = readNumber(
		'Service__EventsFailureGraceMilliseconds',
		30000),
}
