local DimensionEnvironment = Volia.DimensionEnvironment
local PlayerSpawn = Volia.Player.Spawn
local LocalState = Volia.Player.LocalState
local stateKey = Volia.Player.StateKey
local playerPhase = Volia.Player.Phase
local requiredChannels = { 'time', 'weather' }
local transition

local function isCurrent(attempt)
	return transition == attempt
		and NetworkIsPlayerActive(PlayerId())
		and LocalState.get(stateKey.PHASE) == playerPhase.INITIAL
		and LocalState.get(stateKey.INITIAL_TRANSITION) == attempt.ticket
end

RegisterNetEvent('volia:player:initial:confirmed', function(ticket, snapshot)
	local attempt = transition
	if source ~= 65535 or attempt == nil or attempt.completed
		or not attempt.modelReady or ticket ~= attempt.ticket or not isCurrent(attempt) then return end
	if DimensionEnvironment.applySnapshot(snapshot)
		and DimensionEnvironment.isReady(snapshot, requiredChannels) then
		attempt.snapshot = snapshot
	end
end)

-- Один цикл на клієнті: не залежить від порядку реплікації PHASE і ticket.
-- Повторні спроби належать тільки актуальному переходу.
CreateThread(function()
	while true do
		local ticket = LocalState.get(stateKey.INITIAL_TRANSITION)
		if NetworkIsPlayerActive(PlayerId())
			and LocalState.get(stateKey.PHASE) == playerPhase.INITIAL
			and type(ticket) == 'string' then
			if transition == nil or transition.ticket ~= ticket then
				transition = { ticket = ticket, startedAt = GetGameTimer() }
			end
			local attempt = transition
			if not attempt.completed then
				if not attempt.modelReady then
					attempt.modelReady = PlayerSpawn.applyInitialModel(function() return isCurrent(attempt) end)
					attempt.snapshot = nil
				end
				if isCurrent(attempt) and attempt.modelReady then
					if attempt.snapshot ~= nil
						and DimensionEnvironment.isReady(attempt.snapshot, requiredChannels) then
						attempt.completed = PlayerSpawn.startAirport(function()
							return isCurrent(attempt) and DimensionEnvironment.isReady(attempt.snapshot, requiredChannels)
						end)
						if attempt.completed then
							PlayerSpawn.reportInitialState(attempt.ticket)
						end
						if not attempt.completed then attempt.snapshot = nil end
					else
						TriggerServerEvent('volia:player:initial:confirm', attempt.ticket)
					end
				end
				if isCurrent(attempt) and not attempt.completed
					and GetGameTimer() - attempt.startedAt >= 15000 and not attempt.warned then
					attempt.warned = true
					print('[volia] Підготовка початкового спавну триває довше очікуваного; повторюємо спроби.')
				end
			end
		else
			transition = nil
		end
		Wait(1000)
	end
end)
