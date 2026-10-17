local stateKey = Volia.World.Time.StateKey
local millisecondsPerDay = 86400000
local receivedAt = nil
local synchronizedTime = nil
local lastLoggedMinute = nil
local presentationOverride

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
	if value == nil then
		return
	end

	synchronizedTime = {
		year = value.year,
		month = value.month,
		day = value.day,
		millisecondsSinceMidnight = (((value.hour * 60) + value.minute) * 60
			+ value.second) * 1000 + value.millisecond,
	}
	receivedAt = GetGameTimer()
	SetClockDate(value.day, value.month, value.year)

	local minuteKey = ('%04d-%02d-%02d %02d:%02d'):format(
		value.year,
		value.month,
		value.day,
		value.hour,
		value.minute)
	if minuteKey ~= lastLoggedMinute then
		lastLoggedMinute = minuteKey
		Volia.Logger.info(('Ігровий час синхронізовано: %04d-%02d-%02d %02d:%02d:%02d.%03d (Europe/Kyiv)'):format(
			value.year,
			value.month,
			value.day,
			value.hour,
			value.minute,
			value.second,
			value.millisecond))
	end
end

AddStateBagChangeHandler(stateKey, 'global', function(_, _, value)
	setTime(value)
end)

CreateThread(function()
	setTime(GlobalState[stateKey])

	while true do
		if presentationOverride ~= nil then
			applyPresentationClock(
				presentationOverride.hour,
				presentationOverride.minute,
				presentationOverride.second)
		elseif synchronizedTime ~= nil then
			local elapsedMilliseconds = (GetGameTimer() - receivedAt) % 4294967296
			local millisecondsSinceMidnight =
				(synchronizedTime.millisecondsSinceMidnight + elapsedMilliseconds)
				% millisecondsPerDay
			local secondsSinceMidnight = math.floor(millisecondsSinceMidnight / 1000)
			local hour = math.floor(secondsSinceMidnight / 3600)
			local minute = math.floor((secondsSinceMidnight % 3600) / 60)
			local second = secondsSinceMidnight % 60

			NetworkOverrideClockTime(hour, minute, second)
		end

		Wait(0)
	end
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then
		NetworkClearClockTimeOverride()
	end
end)
