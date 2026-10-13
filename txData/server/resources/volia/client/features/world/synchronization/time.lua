local stateKey = Volia.World.Time.StateKey
local millisecondsPerDay = 86400000
local receivedAt = nil
local synchronizedTime = nil
local lastLoggedMinute = nil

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
		if synchronizedTime ~= nil then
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
