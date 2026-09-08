local DimensionEnvironment = Volia.DimensionEnvironment
local PlayerSpawn = Volia.Player.Spawn
local LocalState = Volia.Player.LocalState
local stateKey = Volia.Player.StateKey
local playerPhase = Volia.Player.Phase
local lastPlayerPhase
local pendingTicket
local completedTicket

local function beginInitialTransition()
	local ticket = LocalState.get(stateKey.INITIAL_TRANSITION)
	if LocalState.get(stateKey.PHASE) ~= playerPhase.INITIAL
		or type(ticket) ~= 'string' or ticket == pendingTicket
		or ticket == completedTicket then return end
	pendingTicket = ticket
	CreateThread(function()
		local deadline = GetGameTimer() + 15000
		while pendingTicket == ticket and GetGameTimer() < deadline do
			if LocalState.get(stateKey.PHASE) ~= playerPhase.INITIAL
				or LocalState.get(stateKey.INITIAL_TRANSITION) ~= ticket then break end
			if NetworkIsPlayerActive(PlayerId()) then
				TriggerServerEvent('volia:player:initial:confirm', ticket)
			end
			Wait(1000)
		end
		if pendingTicket == ticket then
			pendingTicket = nil
			print('[volia] Не отримано підтвердження стартового виміру; спавн скасовано.')
		end
	end)
end

RegisterNetEvent('volia:player:initial:confirmed', function(ticket)
	if source ~= 65535 or ticket ~= pendingTicket
		or LocalState.get(stateKey.INITIAL_TRANSITION) ~= ticket
		or LocalState.get(stateKey.PHASE) ~= playerPhase.INITIAL then return end
	pendingTicket = nil
	CreateThread(function()
		if not PlayerSpawn.applyInitialModel() then return end
		if LocalState.get(stateKey.INITIAL_TRANSITION) ~= ticket
			or LocalState.get(stateKey.PHASE) ~= playerPhase.INITIAL then return end
		completedTicket = ticket
		PlayerSpawn.startAirport()
	end)
end)

local function handlePlayerPhase(phase)
	if phase == lastPlayerPhase then
		return
	end

	lastPlayerPhase = phase
	pendingTicket = nil
	if phase == nil then
		return
	end

	DimensionEnvironment.requestSync()

	if phase ~= playerPhase.INITIAL then
		return
	end

	beginInitialTransition()
end

LocalState.onChange(stateKey.INITIAL_TRANSITION, function()
	-- State bag callback виконується до оновлення значення у LocalState.
	CreateThread(function() Wait(0) beginInitialTransition() end)
end)

LocalState.onChange(stateKey.PHASE, function(phase)
	CreateThread(function() Wait(0) handlePlayerPhase(phase) end)
end)

CreateThread(function()
	while not NetworkIsPlayerActive(PlayerId()) do
		Wait(0)
	end

	handlePlayerPhase(LocalState.get(stateKey.PHASE))
end)
