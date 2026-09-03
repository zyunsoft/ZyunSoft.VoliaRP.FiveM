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
	eventsPollIntervalMilliseconds = readNumber(
		'Service__Events__PollIntervalMilliseconds',
		100),
	eventsPollRetryDelayMilliseconds = readNumber(
		'Service__Events__PollRetryDelayMilliseconds',
		5000),
	eventsStartupDelayMilliseconds = readNumber(
		'Service__Events__StartupDelayMilliseconds',
		1000),
	eventsPollTake = readNumber('Service__Events__PollTake', 50),
	eventsPollLeaseSeconds = readNumber('Service__Events__PollLeaseSeconds', 30),
	eventsHealthTimeoutMilliseconds = readNumber(
		'Service__Events__HealthTimeoutMilliseconds',
		10000),
	eventsFailureGraceMilliseconds = readNumber(
		'Service__Events__FailureGraceMilliseconds',
		30000),
}
