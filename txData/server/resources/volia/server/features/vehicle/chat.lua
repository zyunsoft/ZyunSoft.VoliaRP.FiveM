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
	[21] = {'у поїзд', 'поїзда', 'поїзд'},
}
local generic = {'в автомобіль', 'автомобіля', 'автомобіль'}
-- Network types are available on the server even when the detailed GTA class is not.
-- 'bike' also covers bicycles; keep that fallback neutral until a class is known.
local typeNames = {
	automobile = generic,
	bike = {'на двоколісний транспорт', 'двоколісного транспорту', 'двоколісний транспорт'},
	boat = names[14], heli = names[15], plane = names[16], train = names[21],
	submarine = {'у підводний човен', 'підводного човна', 'підводний човен'},
	trailer = {'у причіп', 'причепа', 'причіп'},
}
local unknown = {'у транспорт', 'транспорту', 'транспорт'}
function Vehicle.formatAction(action, gender, vehicleClass, targetLocked, context)
	context = type(context)=='table' and context or {}
	local name = names[vehicleClass] or typeNames[context.vehicleType]
		or (type(vehicleClass)=='number' and vehicleClass>=0 and vehicleClass<=22 and generic) or unknown
	local female = tonumber(gender) == 2
	if action == 'enter' then
		local seat = context.seat
		local role = ''
		if seat == -1 then
			role = (context.vehicleType=='plane' or context.vehicleType=='heli' or vehicleClass==15 or vehicleClass==16)
				and ' на місце пілота' or ' за кермо'
		elseif type(seat)=='number' and seat%1==0 and seat>=0 and seat<=15 then
			role = (' на пасажирське місце №%d'):format(seat+1)
		end
		return 'сісти ' .. name[1] .. role .. '.'
	end
	if action == 'startEngine' then return 'завести двигун ' .. name[2] .. '.' end
	if action == 'stopEngine' then return (female and 'заглушила' or 'заглушив') .. ' двигун ' .. name[2] .. '.' end
	if action == 'seatbeltOn' then return (female and 'пристебнула' or 'пристебнув') .. ' пасок безпеки.' end
	if action == 'seatbeltOff' then return (female and 'відстебнула' or 'відстебнув') .. ' пасок безпеки.' end
	if action == 'flip' then return (female and 'перевернула ' or 'перевернув ') .. name[3] .. ', доклавши фізичних зусиль.' end
	if action == 'push' then return female and 'уперлася руками в автомобіль і почала його штовхати.'
		or 'уперся руками в автомобіль і почав його штовхати.' end
	if action == 'toggleLocks' then return (targetLocked and 'замкнути ' or 'відімкнути ') .. name[3] .. '.' end
	return nil
end

function Vehicle.publishCompleted(player, action, character, vehicle, operationId)
	if (action ~= 'stopEngine' and action ~= 'seatbeltOn' and action ~= 'seatbeltOff' and action ~= 'flip' and action ~= 'push')
		or type(character) ~= 'table' or type(vehicle) ~= 'table' then return false end
	local text = Vehicle.formatAction(action, character.gender, vehicle.class, nil, {vehicleType=vehicle.type})
	local options = operationId and {source='vehicle:' .. action, id=operationId} or nil
	return Volia.Player.Chat.publishAction(player, 'me', text, nil, options)
end

function Vehicle.publishAttempt(player, action, character, vehicle, outcome, targetLocked, operationId, context)
	if type(character) ~= 'table' or type(vehicle) ~= 'table' or type(outcome) ~= 'boolean' then return false end
	local text = (action=='push' and 'зрушити транспорт з місця.')
		or (action=='flip' and 'перевернути транспорт на колеса.')
		or Vehicle.formatAction(action, character.gender, vehicle.class, targetLocked,
			{vehicleType=vehicle.type,seat=type(context)=='table' and context.seat or nil})
	if not text then return false end
	local options=operationId and {source='vehicle:'..action..':attempt',id=operationId} or nil
	return Volia.Player.Chat.publishAction(player, 'try', text, outcome and 'success' or 'failure',options)
end
