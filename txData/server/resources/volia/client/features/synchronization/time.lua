local stateKey = Volia.World.Time.StateKey
local receivedAt = nil
local synchronizedTime = nil
local lastLoggedMinute = nil
local lastAppliedDate
local presentationOverride
local cachedDateTimeUnixSeconds
local cachedDateTimeUtcOffsetMinutes
local cachedDateTime

local function applyPresentationClock(hour, minute, second)
	SetClockTime(hour, minute, second)
	NetworkOverrideClockTime(hour, minute, second)
end

function Volia.World.Time.setPresentationOverride(owner, hour, minute, second)
	if type(owner) ~= 'string' or owner == ''
		or type(hour) ~= 'number' or hour < 0 or hour > 23 or hour % 1 ~= 0
		or type(minute) ~= 'number' or minute < 0 or minute > 59 or minute % 1 ~= 0
		or type(second) ~= 'number' or second < 0 or second > 59 or second % 1 ~= 0 then
		Volia.Logger.error('Некоректні параметри локального режиму часу інтерфейсу.')
		return false
	end
	if presentationOverride ~= nil
		and presentationOverride.owner == owner
		and presentationOverride.hour == hour
		and presentationOverride.minute == minute
		and presentationOverride.second == second then
		return true
	end

	presentationOverride = { owner = owner, hour = hour, minute = minute, second = second }
	applyPresentationClock(hour, minute, second)
	Volia.Logger.info(('Увімкнено локальний час для екрана %s: %02d:%02d:%02d.'):format(
		owner, hour, minute, second))
	return true
end

function Volia.World.Time.clearPresentationOverride(owner)
	if presentationOverride == nil or presentationOverride.owner ~= owner then return false end
	presentationOverride = nil
	Volia.Logger.info(('Вимкнено локальний час екрана %s.'):format(owner))
	return true
end

local function setTime(value)
	if type(value) ~= 'table'
		or type(value.unixTimeMilliseconds) ~= 'number'
		or type(value.utcOffsetMinutes) ~= 'number' then
		return
	end

	synchronizedTime = {
		unixTimeMilliseconds = value.unixTimeMilliseconds,
		utcOffsetMinutes = value.utcOffsetMinutes,
	}
	receivedAt = GetGameTimer()
	lastAppliedDate = nil

	local currentTime = Volia.World.Time.getCurrentDateTime()
	if currentTime ~= nil then
		SetClockDate(currentTime.day, currentTime.month, currentTime.year)
	end

	local minuteKey = currentTime ~= nil and ('%04d-%02d-%02d %02d:%02d'):format(
		currentTime.year,
		currentTime.month,
		currentTime.day,
		currentTime.hour,
		currentTime.minute) or 'unknown'
	if minuteKey ~= lastLoggedMinute then
		lastLoggedMinute = minuteKey
		if currentTime ~= nil then
			Volia.Logger.info(('Ігровий час синхронізовано: %04d-%02d-%02d %02d:%02d:%02d.%03d (Europe/Kyiv)'):format(
				currentTime.year,
				currentTime.month,
				currentTime.day,
				currentTime.hour,
				currentTime.minute,
				currentTime.second,
				currentTime.millisecond))
		end
	end
end

function Volia.World.Time.getCurrentDateTime()
	if synchronizedTime == nil or receivedAt == nil then
		return nil
	end

	local elapsedMilliseconds = (GetGameTimer() - receivedAt) % 4294967296
	local unixTimeMilliseconds = synchronizedTime.unixTimeMilliseconds + elapsedMilliseconds
	local unixTimeSeconds = math.floor(unixTimeMilliseconds / 1000)
	local utcOffsetMinutes = synchronizedTime.utcOffsetMinutes

	if cachedDateTime == nil
		or unixTimeSeconds ~= cachedDateTimeUnixSeconds
		or utcOffsetMinutes ~= cachedDateTimeUtcOffsetMinutes then
		cachedDateTime = Volia.World.Time.toLocalDateTime(unixTimeMilliseconds, utcOffsetMinutes)
		cachedDateTimeUnixSeconds = unixTimeSeconds
		cachedDateTimeUtcOffsetMinutes = utcOffsetMinutes
	else
		cachedDateTime.millisecond = math.floor(unixTimeMilliseconds % 1000)
	end

	return cachedDateTime
end

local function updateGameDate(currentTime)
	if currentTime == nil then return end

	local dateKey = ('%04d-%02d-%02d'):format(currentTime.year, currentTime.month, currentTime.day)
	if dateKey == lastAppliedDate then return end

	lastAppliedDate = dateKey
	SetClockDate(currentTime.day, currentTime.month, currentTime.year)
end

AddStateBagChangeHandler(stateKey, 'global', function(_, _, value)
	setTime(value)
end)

CreateThread(function()
	setTime(GlobalState[stateKey])

	while true do
		local currentTime = Volia.World.Time.getCurrentDateTime()
		updateGameDate(currentTime)

		if presentationOverride ~= nil then
			applyPresentationClock(
				presentationOverride.hour,
				presentationOverride.minute,
				presentationOverride.second)
		elseif currentTime ~= nil then
			NetworkOverrideClockTime(currentTime.hour, currentTime.minute, currentTime.second)
		end

		Wait(0)
	end
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then
		NetworkClearClockTimeOverride()
	end
end)
