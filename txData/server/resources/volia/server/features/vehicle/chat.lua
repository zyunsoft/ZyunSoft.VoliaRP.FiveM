local Vehicle = Volia.Vehicle
local names = {
	[8] = {'на мотоцикл', 'мотоцикла', 'мотоцикл'},
	[9] = {'у позашляховик', 'позашляховика', 'позашляховик'},
	[10] = {'у вантажівку', 'вантажівки', 'вантажівку'},
	[11] = {'у вантажівку', 'вантажівки', 'вантажівку'},
	[13] = {'на велосипед', 'велосипеда', 'велосипед'},
	[14] = {'у човен', 'човна', 'човен'},
	[15] = {'у гелікоптер', 'гелікоптера', 'гелікоптер'},
	[16] = {'у літак', 'літака', 'літак'},
	[17] = {'у транспорт', 'транспорту', 'транспорт'},
	[20] = {'у вантажівку', 'вантажівки', 'вантажівку'},
}
local generic = {'в автомобіль', 'автомобіля', 'автомобіль'}
function Vehicle.formatAction(action, gender, vehicleClass, targetLocked)
	local name = names[vehicleClass] or generic
	local female = tonumber(gender) == 2
	local tried = female and 'спробувала' or 'спробував'
	if action == 'enter' then return tried .. ' сісти ' .. name[1] .. '.' end
	if action == 'startEngine' then return tried .. ' завести двигун ' .. name[2] .. '.' end
	if action == 'stopEngine' then return (female and 'заглушила' or 'заглушив') .. ' двигун ' .. name[2] .. '.' end
	if action == 'seatbeltOn' then return (female and 'пристебнула' or 'пристебнув') .. ' пасок безпеки.' end
	if action == 'seatbeltOff' then return (female and 'відстебнула' or 'відстебнув') .. ' пасок безпеки.' end
	if action == 'toggleLocks' then return tried .. (targetLocked and ' замкнути ' or ' відімкнути ') .. name[3] .. '.' end
	return nil
end

function Vehicle.publishCompleted(player, action, character, vehicle)
	if (action ~= 'stopEngine' and action ~= 'seatbeltOn' and action ~= 'seatbeltOff')
		or type(character) ~= 'table' or type(vehicle) ~= 'table' then return false end
	local text = Vehicle.formatAction(action, character.gender, vehicle.class)
	return Volia.Player.Chat.publishAction(player, 'me', text)
end

function Vehicle.publishAttempt(player, action, character, vehicle, outcome, targetLocked)
	if type(character) ~= 'table' or type(vehicle) ~= 'table' or type(outcome) ~= 'boolean' then return false end
	local text = Vehicle.formatAction(action, character.gender, vehicle.class, targetLocked)
	if not text then return false end
	return Volia.Player.Chat.publishAction(player, 'try', text, outcome and 'success' or 'failure')
end
