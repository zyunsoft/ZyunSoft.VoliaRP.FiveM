-- The registry owns session lifetime and input; individual types own their rules.
local Minigames = {}
Volia.Minigames = Minigames
local types, active, sequence = {}, nil, 0
local stopped = false
local finish
local function yes(value) return value == true or value == 1 end
local function elapsed(now, before) return Volia.Clock.elapsed(before,now) end

function Minigames.register(id, definition)
	assert(type(id) == 'string' and id:match('^[%w_-]+$') and types[id] == nil, 'Invalid minigame type')
	assert(type(definition) == 'table' and type(definition.create) == 'function', 'Invalid minigame definition')
	types[id] = definition
	local disposed = false
	return function()
		if disposed then return end
		disposed = true
		if types[id] ~= definition then return end
		types[id] = nil
		if active and active.kind == id then finish(active, 'cancelled') end
	end
end

local function snapshot(session)
	if not session then return {visible=false} end
	local key
	if session.control then key=Volia.UI.controlKey(session.control, session.control==24 and 'ЛКМ' or 'E') end
	return {visible=true, id=session.id, type=session.kind, title=session.title, description=session.description,
		key=key, progress=session.game.progress, status=session.status,
		holdThreshold=session.game.holdThreshold,
		holdProgress=session.game.holdDuration and session.game.heldSeconds/session.game.holdDuration*100 or nil}
end
local function publish(session)
	local ok, err = pcall(function() Volia.UI.send({type='ui:minigame', payload=snapshot(session)}) end)
	if not ok then Volia.Logger.error(('Minigame presentation failed: %s'):format(tostring(err))) end
	return ok
end
function Minigames.getState() return snapshot(active) end
function Minigames.isActive() return active ~= nil end

finish = function(session, result)
	if active ~= session then return end
	active = nil
	if session.control then
		local consumed, consumeError = pcall(Volia.UI.consumeGameplayControl, session.control, 500)
		if not consumed then Volia.Logger.error('Minigame input consumption failed: '..tostring(consumeError)) end
	end
	local released, releaseError = pcall(session.releaseInput)
	if not released then Volia.Logger.error('Minigame input cleanup failed: '..tostring(releaseError)) end
	if result == 'success' then
		session.status, session.game.progress = 'success', 100
		publish(session)
		local completedSequence = sequence
		SetTimeout(250, function() if not active and sequence == completedSequence then publish(nil) end end)
	else
		publish(nil)
	end
	local ok, err = pcall(session.complete, result, session.id)
	if not ok then Volia.Logger.error(('Minigame completion failed: %s'):format(tostring(err))) end
end
function Minigames.cancel(id)
	if active and (id == nil or id == active.id) then finish(active, 'cancelled'); return true end
	return false
end

function Minigames.start(kind, config, complete)
	if stopped or active or type(config) ~= 'table' or type(complete) ~= 'function' then return nil end
	local definition = types[kind]
	if not definition then return nil end
	local ped = PlayerPedId()
	local control = config.control
	if definition.input ~= false and control == nil then
		control = 51
		for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
			if binding.event == 'volia:context-menu:target:toggle' then control = binding.control; break end
		end
		if kind == 'button-mash' and GetVehiclePedIsIn(ped, false) ~= 0 then control = 24 end
	end
	if definition.input == false then control=nil
	elseif type(control) ~= 'number' or control % 1 ~= 0 or control < 0 or control > 400 then return nil end
	if config.minimumDurationMs ~= nil and (type(config.minimumDurationMs) ~= 'number'
		or config.minimumDurationMs ~= config.minimumDurationMs or config.minimumDurationMs < 0
		or config.minimumDurationMs > 2147483647) then return nil end
	local ok, game = pcall(definition.create, config)
	if not ok or type(game) ~= 'table' or type(game.update) ~= 'function' then return nil end
	if config.inputAction ~= nil and (type(config.inputAction) ~= 'string' or config.inputAction == '') then return nil end
	local token = config.inputOwner or {}
	local release = Volia.UI.acquireGameplayInput(token, config.inputAction)
	if not release then return nil end
	sequence = sequence + 1
	local session = {id=('%s:%d'):format(GetCurrentResourceName(), sequence), kind=kind, control=control,
		title=type(config.title)=='string' and config.title or '',
		description=type(config.description)=='string' and config.description or '',
		game=game, complete=complete, token=token, releaseInput=release, ped=ped,startedAt=GetGameTimer()}
	active = session
	if not publish(session) then
		active = nil
		release()
		return nil
	end
	CreateThread(function()
		local ok, err = xpcall(function()
			local previous, published = GetGameTimer(), GetGameTimer()
			local armed = false
			while active == session do
				if not Volia.UI.isGameplayInputAvailable(token, config.inputAction) or PlayerPedId() ~= session.ped
					or not yes(DoesEntityExist(session.ped)) or yes(IsEntityDead(session.ped)) then
					finish(session, 'cancelled'); break
				end
				Volia.UI.blockGameplayControlsWithCamera()
				local now = GetGameTimer()
				if yes(IsDisabledControlJustPressed(0, 200)) or yes(IsDisabledControlJustPressed(0, 322)) then
					Volia.UI.consumePausePress()
					finish(session, 'cancelled'); break
				end
				if control and not yes(IsDisabledControlPressed(0, control)) then armed = true end
				local pressed = control and armed and yes(IsDisabledControlJustPressed(0, control)) or false
				if pressed then armed = false end
				local okUpdate, result = pcall(game.update, game, elapsed(now, previous) / 1000, pressed)
				previous = now
				if not okUpdate then
					Volia.Logger.error(('Minigame update failed: %s'):format(tostring(result)))
					finish(session, 'failure'); break
				end
				if result == 'failure' or (result == 'success' and elapsed(now,session.startedAt)>=(config.minimumDurationMs or 0)) then finish(session, result); break end
				if elapsed(now, published) >= 100 then publish(session); published = now end
				Wait(0)
			end
		end, debug.traceback)
		if not ok and active == session then
			Volia.Logger.error(('Minigame session failed: %s'):format(tostring(err)))
			finish(session, 'failure')
		end
	end)
	return session.id
end

Volia.UI.callback('minigame-state', function(_, callback) callback({ok=true, minigame=Minigames.getState()}) end)
AddEventHandler('volia:player:character:loading', function() Minigames.cancel() end)
AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then stopped = true; Minigames.cancel() end
end)
