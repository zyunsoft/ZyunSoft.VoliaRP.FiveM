Volia = Volia or {}
Volia.World = Volia.World or {}

Volia.World.Time = {
	StateKey = 'volia:worldTime',
}

-- Converts Unix days to a Gregorian date without os, which is unavailable in the FiveM client sandbox.
local function dateFromUnixDays(daysSinceEpoch)
	local shiftedDays = daysSinceEpoch + 719468
	local era = math.floor(shiftedDays / 146097)
	local dayOfEra = shiftedDays - era * 146097
	local yearOfEra = math.floor((dayOfEra
		- math.floor(dayOfEra / 1460)
		+ math.floor(dayOfEra / 36524)
		- math.floor(dayOfEra / 146096)) / 365)
	local year = yearOfEra + era * 400
	local dayOfYear = dayOfEra
		- (365 * yearOfEra + math.floor(yearOfEra / 4) - math.floor(yearOfEra / 100))
	local monthPart = math.floor((5 * dayOfYear + 2) / 153)
	local day = dayOfYear - math.floor((153 * monthPart + 2) / 5) + 1
	local month = monthPart + (monthPart < 10 and 3 or -9)

	if month <= 2 then year = year + 1 end

	return year, month, day
end

function Volia.World.Time.toLocalDateTime(unixTimeMilliseconds, utcOffsetMinutes)
	if type(unixTimeMilliseconds) ~= 'number' or type(utcOffsetMinutes) ~= 'number' then
		return nil
	end

	local localSeconds = math.floor(unixTimeMilliseconds / 1000) + utcOffsetMinutes * 60
	local daysSinceEpoch = math.floor(localSeconds / 86400)
	local secondsSinceMidnight = localSeconds - daysSinceEpoch * 86400
	local year, month, day = dateFromUnixDays(daysSinceEpoch)

	return {
		year = year,
		month = month,
		day = day,
		hour = math.floor(secondsSinceMidnight / 3600),
		minute = math.floor((secondsSinceMidnight % 3600) / 60),
		second = secondsSinceMidnight % 60,
		millisecond = math.floor(unixTimeMilliseconds % 1000),
	}
end
