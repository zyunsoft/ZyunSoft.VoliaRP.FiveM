local Vehicle = Volia.Vehicle
function Vehicle.formatAction(action, gender, vehicleClass, targetLocked, context)
	context = type(context)=='table' and context or {}
	local name = Vehicle.typeText(vehicleClass, context.vehicleType)
	local female = tonumber(gender) == 2
	local automobile = context.vehicleType=='automobile' or (type(vehicleClass)=='number' and vehicleClass~=8 and vehicleClass~=13 and vehicleClass<=12)
	local function passenger(seat)
		return seat==0 and automobile and 'на переднє пасажирське місце' or ('на пасажирське місце №%d'):format(seat+1)
	end
	if action == 'enter' then
		local seat = context.seat
		local role = ''
		if seat == -1 then
			role = (context.vehicleType=='plane' or context.vehicleType=='heli' or vehicleClass==15 or vehicleClass==16)
				and ' на місце пілота' or ' за кермо'
		elseif type(seat)=='number' and seat%1==0 and seat>=0 and seat<=15 then
			role = ' ' .. passenger(seat)
		end
		return 'сісти ' .. name.enter .. role .. '.'
	end
	if action == 'exit' then return 'вийти з ' .. name.genitive .. '.' end
	if action == 'seatSwap' then return 'обмінятися місцями у транспорті.' end
	if action == 'seatTransfer' then
		local pilot=context.vehicleType=='plane' or context.vehicleType=='heli'
		local place=context.seat==-1 and (pilot and 'на місце пілота' or 'на водійське місце') or passenger(context.seat or 0)
		return (context.attempt and 'пересісти ' or female and 'пересіла ' or 'пересів ') .. place .. ' ' .. name.genitive .. '.'
	end
	if action == 'startEngine' then return 'завести двигун ' .. name.genitive .. '.' end
	if action=='openDoor' or action=='closeDoor' then
		local part=Vehicle.State.doorNames[context.door]
		if not part then return nil end
		return (action=='openDoor' and (female and 'відчинила' or 'відчинив') or (female and 'зачинила' or 'зачинив'))..': '..part..' '..name.genitive..'.'
	end
	if action == 'stopEngine' then return (context.attempt and 'заглушити' or female and 'заглушила' or 'заглушив') .. ' двигун ' .. name.genitive .. '.' end
	if action == 'seatbeltOn' then return (female and 'витягнула' or 'витягнув') .. ' пасок безпеки та ' .. (female and 'застебнула' or 'застебнув') .. ' його.' end
	if action == 'seatbeltOff' then return (female and 'натиснула' or 'натиснув') .. ' на кнопку замка й ' .. (female and 'відстебнула' or 'відстебнув') .. ' пасок безпеки.' end
	if action == 'ejectStart' then return (female and 'почала' or 'почав') .. ' виштовхувати пасажира з ' .. name.genitive .. '.' end
	if action == 'extractStart' then return (female and 'приготувалася' or 'приготувався') .. ' витягнути людину з ' .. (context.seat==-1 and 'водійського' or 'пасажирського') .. ' місця ' .. name.genitive .. '.' end
	if action == 'hotwireStart' then return (female and 'нахилилася' or 'нахилився') .. ' до замка запалювання ' .. name.genitive .. ', намагаючись запустити двигун без ключа.' end
	if action == 'hotwire' then return 'запустити двигун ' .. name.genitive .. ' без ключа.' end
	if action == 'lockpickStart' then return (female and 'почала' or 'почав') .. ' зламувати замок дверей ' .. name.genitive .. '.' end
	if action == 'lockpick' then return 'зламати замок дверей ' .. name.genitive .. '.' end
	if action == 'flipStart' then return (female and 'уперлася' or 'уперся') .. ' руками ' .. name.enter .. ', намагаючись поставити ' .. name.pronoun .. ' на колеса.' end
	if action == 'seatSwapStart' then return (female and 'приготувалася' or 'приготувався') .. ' обмінятися місцями у транспорті.' end
	if action == 'seatTransferStart' then return (female and 'почала' or 'почав') .. ' пересідати на інше місце у транспорті.' end
	if action == 'push' then return (female and 'уперлася руками ' or 'уперся руками ') .. name.enter .. (female and ' і почала ' or ' і почав ') .. name.pronoun .. ' штовхати.' end
	if action == 'toggleLocks' then return (targetLocked and 'замкнути ' or 'відімкнути ') .. name.accusative .. '.' end
	return nil
end

function Vehicle.publishCompleted(player, action, character, vehicle, operationId, context)
	if (action ~= 'seatbeltOn' and action ~= 'seatbeltOff' and action ~= 'openDoor' and action ~= 'closeDoor' and action ~= 'stopEngine' and action ~= 'push' and action ~= 'seatTransfer' and action ~= 'flipStart' and action ~= 'seatSwapStart' and action ~= 'seatTransferStart' and action ~= 'lockpickStart' and action ~= 'hotwireStart' and action ~= 'extractStart' and action ~= 'ejectStart')
		or type(character) ~= 'table' or type(vehicle) ~= 'table' then return false end
	local text = Vehicle.formatAction(action, character.gender, vehicle.class, nil, {vehicleType=vehicle.type,seat=type(context)=='table' and context.seat or nil,door=type(context)=='table' and context.door or nil})
	local options = operationId and {source='vehicle:' .. action, id=operationId} or nil
	local reported=Volia.Player.Chat.publishAction(player, 'me', text, nil, options)
	if reported and action~='push' then Vehicle.publishOutcome(player,action,vehicle,true,operationId,context) end
	return reported
end

function Vehicle.publishAttempt(player, action, character, vehicle, outcome, targetLocked, operationId, context)
	if action=='flip' or action=='seatbeltOn' or action=='seatbeltOff' then return false end -- Physical recovery uses ME and a factual DO outcome.
	if type(character) ~= 'table' or type(vehicle) ~= 'table' or type(outcome) ~= 'boolean' then return false end
	local text = (action=='push' and 'зрушити транспорт з місця.')
		or Vehicle.formatAction(action, character.gender, vehicle.class, targetLocked,
			{vehicleType=vehicle.type,seat=type(context)=='table' and context.seat or nil,attempt=true})
	if not text then return false end
	local options=operationId and {source='vehicle:'..action..':attempt',id=operationId} or {}
 options.feedback=false -- The terminal DO below owns the one factual private outcome.
	local reported=Volia.Player.Chat.publishAction(player, 'try', text, outcome and 'success' or 'failure',options)
	if reported then Vehicle.publishOutcome(player,action,vehicle,outcome,operationId,context,targetLocked) end
	return reported
end

-- Flush observable earlier results before narrating a dependent action.
function Vehicle.prepareRoleplay(player)
 if Vehicle.EntryServer and Vehicle.EntryServer.flush then Vehicle.EntryServer.flush(player) end
 if Vehicle.Engine and Vehicle.Engine.flush then Vehicle.Engine.flush(player) end
 if Vehicle.SeatbeltServer and Vehicle.SeatbeltServer.cancelExit then Vehicle.SeatbeltServer.cancelExit(player) end
 if Volia.Player.Injuries and Volia.Player.Injuries.cancelCareReport then Volia.Player.Injuries.cancelCareReport(player) end
end

-- Every terminal vehicle action has one matching DO; preparation messages do not.
local function outcomeSeat(vehicle,context)
 local seat=context.seat
 local pilot=vehicle.type=='plane' or vehicle.type=='heli' or vehicle.class==15 or vehicle.class==16
 if seat==-1 then return pilot and 'місце пілота' or 'водійське місце' end
 if seat==0 and (vehicle.type=='automobile' or type(vehicle.class)=='number' and vehicle.class>=0 and vehicle.class<=12 and vehicle.class~=8) then return 'переднє пасажирське місце' end
 if type(seat)=='number' and seat%1==0 and seat>=0 and seat<=15 then return ('пасажирське місце №%d'):format(seat+1) end
 return 'обране місце'
end
function Vehicle.formatOutcome(action, vehicle, success, context, targetLocked)
 context=type(context)=='table' and context or {}
 local seat=outcomeSeat(vehicle,context)
 local vehicleName=Vehicle.typeText(vehicle.class,vehicle.type).genitive
 if action=='openDoor' or action=='closeDoor' or action=='door' then
  local part=Vehicle.State.doorNames[context.door] or 'Деталь транспорту'
  if not success then return 'Не вдалося змінити положення: '..part..'.' end
  return part..(action=='openDoor' and ': відчинено.' or ': зачинено.')
 end
 if context.cancelled then return 'Спробу '..(action=='seatSwap' and 'обміну місцями' or action=='seatTransfer' and 'пересадки' or action=='flip' and 'перевертання транспорту' or action=='push' and 'штовхання транспорту' or action=='exit' and 'виходу з транспорту' or action=='extract' and 'примусової висадки' or action=='hotwire' and 'злому запалювання' or action=='lockpick' and 'злому замка' or 'взаємодії з транспортом')..' скасовано.' end
 if context.unconfirmed and action=='enter' then return 'Посадку на '..seat..' '..vehicleName..' не вдалося підтвердити.' end
 if context.unconfirmed then return 'Результат '..(action=='enter' and 'посадки' or action=='extract' and 'примусової висадки' or action=='hotwire' and 'злому запалювання' or action=='lockpick' and 'злому замка' or action=='toggleLocks' and 'зміни замків' or action=='flip' and 'перевертання' or 'зміни стану двигуна')..' не вдалося підтвердити.' end
 if action=='enter' then
  if success then return 'Посадку на '..seat..' '..vehicleName..' завершено.' end
  return context.locked and ('Двері '..vehicleName..' замкнені; сісти на '..seat..' не вдалося.')
   or ('Сісти на '..seat..' '..vehicleName..' не вдалося.')
 end
 if action=='exit' then return success and 'Салон транспорту залишено.' or context.belt and 'Пристебнутий пасок утримує тіло в сидінні.' or 'Вийти з транспорту не вдалося.' end
 if action=='seatbeltOn' then return success and 'Пасок безпеки застебнутий і утримує тіло в сидінні.' or 'Застебнути пасок не вдалося; він залишається відстебнутим.' end
 if action=='seatbeltOff' then return success and 'Пасок безпеки відстебнутий, тіло більше не утримується ним у сидінні.' or 'Відстебнути пасок не вдалося; він залишається застебнутим.' end
 if action=='startEngine' then return success and 'Двигун '..Vehicle.typeText(vehicle.class,vehicle.type).genitive..' запрацював.' or 'Спроба запустити двигун не вдалася.' end
 if action=='stopEngine' then return success and 'Двигун '..Vehicle.typeText(vehicle.class,vehicle.type).genitive..' вимкнений.' or 'Спроба вимкнути двигун не вдалася.' end
 if action=='extract' then return success and 'Людину витягнуто з транспорту.' or 'Витягнути людину з транспорту не вдалося.' end
 if action=='hotwire' then return success and 'Двигун запущено без ключа.' or 'Запалювання не піддалося; двигун не запустився.' end
 if action=='lockpick' then return success and 'Замок піддався; двері транспорту відімкнені.'
  or context.alarm and 'Замок не піддався; спрацювала сигналізація транспорту.' or 'Замок не піддався; двері залишаються замкненими.' end
 if action=='toggleLocks' then
  if success then return targetLocked and 'Замки транспорту замкнені.' or 'Замки транспорту відімкнені.' end
  return targetLocked and 'Замкнути транспорт не вдалося.' or 'Відімкнути транспорт не вдалося.'
 end
 if action=='seatTransfer' then return 'Пересадку на '..seat..' '..vehicleName..(success and ' завершено.' or ' не завершено.') end
 if action=='seatSwap' then return success and ('Обмін місцями завершено; персонаж пересів на '..seat..' '..vehicleName..'.') or ('Обмін місцями не відбувся; пересісти на '..seat..' '..vehicleName..' не вдалося.') end
 if action=='push' then return success and 'Транспорт зрушив із місця.' or 'Зрушити транспорт із місця не вдалося.' end
 if action=='flip' then return success and 'Транспорт поставлено на колеса.' or 'Поставити транспорт на колеса не вдалося.' end
end
function Vehicle.publishOutcome(player,action,vehicle,success,operationId,context,targetLocked)
 local text=Vehicle.formatOutcome(action,vehicle,success,context,targetLocked)
 if not text then return false end
 local options=operationId and {source='vehicle:'..action..':outcome',id=operationId} or {}
 if type(context)=='table' and context.feedback==false then
  options.feedback=false
 elseif not success and not (type(context)=='table' and (context.cancelled or context.unconfirmed)) then
  options.feedback={type='error',title='Транспорт',message=text}
 end
 return Volia.Player.Chat.publishAction(player,'do',text,nil,options)
end
function Vehicle.publishCancelled(player,action,character,vehicle,operationId)
 return Vehicle.publishOutcome(player,action,vehicle,false,operationId,{cancelled=true})
end
