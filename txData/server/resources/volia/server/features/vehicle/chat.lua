local Vehicle = Volia.Vehicle
function Vehicle.formatAction(action, gender, vehicleClass, targetLocked, context)
	context = type(context)=='table' and context or {}
	local name = Vehicle.typeText(vehicleClass, context.vehicleType)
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
		return 'сісти ' .. name.enter .. role .. '.'
	end
	if action == 'seatSwap' then return 'обмінятися місцями у транспорті.' end
	if action == 'seatTransfer' then
		local pilot=context.vehicleType=='plane' or context.vehicleType=='heli'
		local place=context.seat==-1 and (pilot and 'на місце пілота' or 'на водійське місце') or ('на пасажирське місце №%d'):format((context.seat or 0)+1)
		return (female and 'пересіла ' or 'пересів ') .. place .. ' ' .. name.genitive .. '.'
	end
	if action == 'startEngine' then return 'завести двигун ' .. name.genitive .. '.' end
	if action == 'stopEngine' then return (female and 'заглушила' or 'заглушив') .. ' двигун ' .. name.genitive .. '.' end
	if action == 'seatbeltOn' then return (female and 'пристебнула' or 'пристебнув') .. ' пасок безпеки.' end
	if action == 'seatbeltOff' then return (female and 'відстебнула' or 'відстебнув') .. ' пасок безпеки.' end
	if action == 'flip' then return (female and 'перевернула ' or 'перевернув ') .. name.accusative .. ', доклавши фізичних зусиль.' end
	if action == 'push' then return (female and 'уперлася руками ' or 'уперся руками ') .. name.enter .. (female and ' і почала ' or ' і почав ') .. name.pronoun .. ' штовхати.' end
	if action == 'toggleLocks' then return (targetLocked and 'замкнути ' or 'відімкнути ') .. name.accusative .. '.' end
	return nil
end

function Vehicle.publishCompleted(player, action, character, vehicle, operationId, context)
	if (action ~= 'stopEngine' and action ~= 'seatbeltOn' and action ~= 'seatbeltOff' and action ~= 'flip' and action ~= 'push' and action ~= 'seatTransfer')
		or type(character) ~= 'table' or type(vehicle) ~= 'table' then return false end
	local text = Vehicle.formatAction(action, character.gender, vehicle.class, nil, {vehicleType=vehicle.type,seat=type(context)=='table' and context.seat or nil})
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
