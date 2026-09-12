local DimensionEnvironment = Volia.DimensionEnvironment

local WorldTime = Volia.WorldTime or {}
Volia.WorldTime = WorldTime

local kyivTimeMode = 'kyiv'
local fixedTimeMode = 'fixed'
local currentTime
local kyivTime
local currentBucket
local changeHandlers = {}

local function normalizeSeconds(seconds)
	local normalizedSeconds = tonumber(seconds)
	if normalizedSeconds == nil
		or normalizedSeconds < 0
		or normalizedSeconds >= 86400 then
		return nil
	end

	return math.floor(normalizedSeconds)
end

---@param handler fun(current: table|nil, kyiv: table|nil, bucket: number|nil)
---@return integer
function WorldTime.onChange(handler)
	if type(handler) ~= 'function' then
		return 0
	end

	changeHandlers[#changeHandlers + 1] = handler
	return #changeHandlers
end

---@param time table
---@return number
local function getCurrentSeconds(time)
	local seconds = time.seconds
	if time.mode ~= fixedTimeMode then
		local elapsedSeconds = math.floor(
			(GetGameTimer() - time.receivedAt) / 1000)
		seconds = seconds + elapsedSeconds
	end

	return seconds % 86400
end

---@param time table|nil
---@return table|nil
local function materializeTime(time)
	if time == nil then
		return nil
	end

	local seconds = getCurrentSeconds(time)
	return {
		mode = time.mode,
		seconds = seconds,
		hour = math.floor(seconds / 3600),
		minute = math.floor(seconds / 60) % 60,
		second = seconds % 60,
	}
end

---@return table|nil
function WorldTime.getCurrent()
	local time = materializeTime(currentTime)
	if time ~= nil then
		time.bucket = currentBucket
	end

	return time
end

---@return table|nil
local function getKyivTime()
	return materializeTime(kyivTime)
end

local function notifyChanged()
	local current = WorldTime.getCurrent()
	local kyiv = getKyivTime()

	for _, handler in ipairs(changeHandlers) do
		local success, errorMessage = pcall(
			handler,
			current,
			kyiv,
			currentBucket)

		if not success then
			print(
				('[WorldTime] Не вдалося обробити зміну часу: %s'):format(
					tostring(errorMessage)))
		end
	end
end

DimensionEnvironment.on('time', function(payload, snapshot)
	currentBucket = type(snapshot) == 'table'
		and tonumber(snapshot.bucket)
		or nil

	if type(payload) ~= 'table'
		or (payload.mode ~= kyivTimeMode and payload.mode ~= fixedTimeMode) then
		currentTime = nil
		kyivTime = nil
		notifyChanged()
		return false
	end

	local seconds = normalizeSeconds(payload.seconds)
	if seconds == nil then
		currentTime = nil
		kyivTime = nil
		notifyChanged()
		return false
	end

	currentTime = {
		mode = payload.mode,
		seconds = seconds,
		receivedAt = GetGameTimer(),
	}

	local kyivPayload = payload.kyiv
	local kyivSeconds = type(kyivPayload) == 'table'
		and normalizeSeconds(kyivPayload.seconds)
		or nil

	kyivTime = kyivSeconds ~= nil and {
		mode = kyivTimeMode,
		seconds = kyivSeconds,
		receivedAt = GetGameTimer(),
	} or nil

	NetworkOverrideClockTime(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
	notifyChanged()
	return true
end)

CreateThread(function()
	while true do
		local synchronizedTime = currentTime
		if synchronizedTime == nil then
			Wait(500)
		else
			local seconds = getCurrentSeconds(synchronizedTime)
			local hour = math.floor(seconds / 3600)
			local minute = math.floor(seconds / 60) % 60
			local second = seconds % 60

			NetworkOverrideClockTime(hour, minute, second)
			Wait(0)
		end
	end
end)
