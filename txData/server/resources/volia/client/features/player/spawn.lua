local State = Volia.Player.State
local Spawn = {}
Volia.Player.Spawn = Spawn
local appearanceStatus
local stateKeys = {
	model = 'player:character:model',
	spawnPosition = 'player:character:spawnPosition',
	face = 'player:character:appearance:face',
	hair = 'player:character:appearance:hair',
}
local pendingSpawn = nil
local isSpawning = false
local hasSpawned = false
local completedSpawnId
local spawnAttempt = 0
local activeSpawn
local function isSameSpawn(first, second)
	if type(first) ~= 'table' or type(second) ~= 'table' then
		return false
	end
	if first.spawnId ~= nil or second.spawnId ~= nil then
		return first.spawnId ~= nil and first.spawnId == second.spawnId
	end

	return first.x == second.x
		and first.y == second.y
		and first.z == second.z
		and first.heading == second.heading
		and first.previewRequestId == second.previewRequestId
		and first.previewCharacterId == second.previewCharacterId
end

local function reportPreviewSpawnFailure(position)
	TriggerEvent('volia:player:character:failed')
	if type(position) ~= 'table' or type(position.previewCharacterId) ~= 'string' or tonumber(position.previewRequestId) == nil then
		return
	end

	TriggerServerEvent('volia:player:character:preview-failed', position.previewCharacterId, tonumber(position.previewRequestId))
end

pcall(function()
	-- Експорт приймає прапорець, але LuaLS не підтягує сигнатуру spawnmanager.
	---@diagnostic disable-next-line: redundant-parameter
	exports.spawnmanager:setAutoSpawn(false)
end)

local function settleSpawnOnGround(attempt)
	local ped = PlayerPedId()
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then
		return false
	end
	local function isCurrent()
		return activeSpawn == attempt and not attempt.cancelled and DoesEntityExist(ped) and PlayerPedId() == ped
	end
	local function hasSafeCollision()
		return DoesEntityExist(ped) and HasCollisionLoadedAroundEntity(ped) and not IsEntityWaitingForWorldCollision(ped)
	end
	local function waitForCollision(timeoutMs)
		local deadlineStartedAt = GetGameTimer()
		local deadlineDuration = timeoutMs
		repeat
			if not isCurrent() then
				return false
			end
			local location = GetEntityCoords(ped)
			RequestCollisionAtCoord(location.x, location.y, location.z)
			Wait(50)
		until not isCurrent() or hasSafeCollision() or Volia.Clock.elapsed(deadlineStartedAt) >= deadlineDuration
		return isCurrent() and hasSafeCollision()
	end

	FreezeEntityPosition(ped, true)
	local placed = Volia.Player.SpawnSurface.place(ped, isCurrent)
	if not isCurrent() then
		if hasSafeCollision() then
			FreezeEntityPosition(ped, false)
		end
		return false
	end

	if not placed then
		placed = Volia.Player.SpawnSurface.place(ped, isCurrent)
		if not isCurrent() then
			if hasSafeCollision() then
				FreezeEntityPosition(ped, false)
			end
			return false
		end
		if not placed then
			return false
		end
	end
	if not waitForCollision(5000) then
		return false
	end

	-- Фізика запускається тільки після підтвердження поверхні та колізій навколо персонажа.
	FreezeEntityPosition(ped, false)
	local settleDeadlineStartedAt = GetGameTimer()
	local settleDeadlineDuration = 5000
	local groundedFrames = 0
	while isCurrent() and Volia.Clock.elapsed(settleDeadlineStartedAt) < settleDeadlineDuration do
		Wait(50)
		if not isCurrent() then
			if DoesEntityExist(ped) then
				FreezeEntityPosition(ped, true)
			end
			return false
		end
		if hasSafeCollision() and IsEntityInWater(ped) then
			local location = GetEntityCoords(ped)
			local hasWater, waterZ = GetWaterHeight(location.x, location.y, location.z)
			if hasWater and location.z < waterZ then
				SetEntityCoordsNoOffset(ped, location.x, location.y, waterZ, true, true, true)
				SetEntityVelocity(ped, 0.0, 0.0, 0.0)
			end
			return true
		end
		local velocity = GetEntityVelocity(ped)
		if hasSafeCollision() and not IsEntityInAir(ped) and not IsPedFalling(ped) and math.abs(velocity.z) <= 0.02 then
			groundedFrames = groundedFrames + 1
			if groundedFrames >= 10 then
				return true
			end
		else
			groundedFrames = 0
		end
	end
	if isCurrent() and DoesEntityExist(ped) then
		FreezeEntityPosition(ped, true)
	end
	return false
end

local function applyPendingSpawn()
	local playerKey = tostring(GetPlayerServerId(PlayerId()))
	if pendingSpawn == nil or isSpawning or appearanceStatus ~= 'ready' then
		return
	end
	local position = pendingSpawn
	local previewRequestId = tonumber(position.previewRequestId)
	local previewCharacterId = position.previewCharacterId
	local x, y, z = tonumber(position.x), tonumber(position.y), tonumber(position.z)
	local heading = tonumber(position.heading)
	if x == nil or y == nil or z == nil or heading == nil then
		pendingSpawn = nil
		Volia.Logger.error('Сервіс повернув некоректну позицію спавну персонажа.')
		reportPreviewSpawnFailure(position)
		return
	end

	local deadlineStartedAt = GetGameTimer()
	local deadlineDuration = 10000
	while
		GetResourceState('spawnmanager') ~= 'started'
		and pendingSpawn == position
		and not isSpawning
		and appearanceStatus == 'ready'
		and Volia.Clock.elapsed(deadlineStartedAt) < deadlineDuration
	do
		Wait(50)
	end
	if pendingSpawn ~= position or isSpawning or appearanceStatus ~= 'ready' then
		return
	end
	if GetResourceState('spawnmanager') ~= 'started' then
		pendingSpawn = nil
		Volia.Logger.error('Spawnmanager не запустився протягом 10 секунд очікування спавну.')
		reportPreviewSpawnFailure(position)
		return
	end

	pendingSpawn = nil
	isSpawning = true
	spawnAttempt = spawnAttempt + 1
	local attempt = {
		id = spawnAttempt,
		position = position,
		cancelled = false,
	}
	activeSpawn = attempt

	local success, errorMessage = pcall(function()
		-- Експорт приймає прапорець, але LuaLS не підтягує сигнатуру spawnmanager.
		---@diagnostic disable-next-line: redundant-parameter
		exports.spawnmanager:setAutoSpawn(false)
		exports.spawnmanager:spawnPlayer({
			x = x,
			y = y,
			z = z,
			heading = heading,
			skipFade = false,
		}, function()
			if activeSpawn ~= attempt then
				return
			end
			local settleCallSucceeded, didSettle = pcall(settleSpawnOnGround, attempt)
			if not settleCallSucceeded then
				local ped = PlayerPedId()
				if ped ~= nil and ped ~= 0 and DoesEntityExist(ped) then
					FreezeEntityPosition(ped, true)
				end
				Volia.Logger.warn(
					('Не вдалося завершити приземлення персонажа: %s'):format(tostring(didSettle))
				)
				didSettle = false
			end
			if activeSpawn ~= attempt then
				return
			end
			isSpawning = false
			activeSpawn = nil
			if attempt.cancelled then
				local nextSpawn = pendingSpawn
				if nextSpawn ~= nil then
					CreateThread(function()
						Wait(0)
						applyPendingSpawn()
					end)
				end
				return
			end
			if not didSettle then
				Volia.Logger.error(
					'Персонаж не приземлився на завантажену поверхню протягом очікування спавну.'
				)
				reportPreviewSpawnFailure(position)
				return
			end
			hasSpawned = true
			local ped = PlayerPedId()
			if ped ~= nil and ped ~= 0 and DoesEntityExist(ped) then
				Volia.Player.Appearance.clearVisibleDamage(ped)
			end
			local spawnedPosition = DoesEntityExist(ped) and GetEntityCoords(ped) or { x = x, y = y, z = z }
			Volia.Logger.debug(
				('Персонаж заспавнений: x=%.3f, y=%.3f, z=%.3f, напрямок=%.3f, позицію стабілізовано=%s.'):format(
					spawnedPosition.x,
					spawnedPosition.y,
					spawnedPosition.z,
					heading,
					tostring(didSettle)
				)
			)
			TriggerEvent('volia:player:character:spawned')
			local nextSpawn = pendingSpawn
			if nextSpawn ~= nil and not isSameSpawn(nextSpawn, position) then
				CreateThread(function()
					Wait(0)
					applyPendingSpawn()
				end)
			else
				pendingSpawn = nil
				completedSpawnId = position.spawnId
			end

			if
				(nextSpawn == nil or isSameSpawn(nextSpawn, position))
				and type(previewRequestId) == 'number'
				and type(previewCharacterId) == 'string'
			then
				Volia.Logger.debug(
					('Спавн для попереднього перегляду персонажа %s завершено.'):format(
						previewCharacterId
					)
				)
				TriggerServerEvent(
					'volia:player:character:preview-ready',
					previewCharacterId,
					previewRequestId,
					{ x = spawnedPosition.x, y = spawnedPosition.y, z = spawnedPosition.z }
				)
			end
		end)
	end)
	if not success then
		isSpawning = false
		activeSpawn = nil
		Volia.Logger.error(
			('Не вдалося заспавнити персонажа через spawnmanager: %s'):format(tostring(errorMessage))
		)
		reportPreviewSpawnFailure(position)
		return
	end
	SetTimeout(25000, function()
		if activeSpawn ~= attempt or not isSpawning then
			return
		end
		attempt.cancelled = true
		activeSpawn = nil
		isSpawning = false
		Volia.Logger.error(
			'Spawnmanager не підтвердив завершення спавну персонажа протягом 25 секунд.'
		)
		reportPreviewSpawnFailure(position)
	end)
end

function Spawn.isSpawning()
	return isSpawning
end
function Spawn.hasSpawned()
	return hasSpawned
end
function Spawn.appearanceLoading()
	appearanceStatus = 'loading'
end
function Spawn.appearanceReady(apply)
	appearanceStatus = 'ready'
	if apply ~= false then
		applyPendingSpawn()
	end
end
function Spawn.appearanceFailed()
	appearanceStatus = 'failed'
	local position = pendingSpawn
	pendingSpawn = nil
	reportPreviewSpawnFailure(position)
end
function Spawn.reset()
	pendingSpawn, completedSpawnId = nil, nil
	hasSpawned = false
	appearanceStatus = nil
	if activeSpawn ~= nil then
		activeSpawn.cancelled = true
	else
		isSpawning = false
	end
end
AddEventHandler('volia:player:character:reset', function(previousId, nextId)
	-- The spawn message may precede the first visual snapshot after NUI/resource recovery.
	local queued = pendingSpawn
	Spawn.reset()
	if nextId ~= nil and queued ~= nil and (queued.previewCharacterId == nextId
		or (previousId == nil and queued.previewCharacterId == nil)) then pendingSpawn = queued end
end)
local function receiveSpawn(position)
	if type(position) ~= 'table' then
		return
	end
	local playerServerId = GetPlayerServerId(PlayerId())
	if position.spawnId ~= nil and position.spawnId == completedSpawnId then
		return
	end
	pendingSpawn = position

	local playerKey = tostring(playerServerId)
	if appearanceStatus == 'failed' then
		pendingSpawn = nil
		reportPreviewSpawnFailure(position)
		return
	end
	if appearanceStatus == 'ready' then
		applyPendingSpawn()
		return
	end
	if appearanceStatus ~= 'loading' then
		TriggerEvent('volia:player:character:appearance-required')
	end
end

RegisterNetEvent('volia:player:character:spawn', receiveSpawn)
CreateThread(function()
	local deadlineStartedAt = GetGameTimer()
	local deadlineDuration = 30000
	local initialized = false
	while Volia.Clock.elapsed(deadlineStartedAt) < deadlineDuration do
		if hasSpawned or isSpawning or appearanceStatus ~= nil then
			initialized = true
			break
		end
		if NetworkIsSessionStarted() and NetworkIsPlayerActive(PlayerId()) then
			local playerServerId = GetPlayerServerId(PlayerId())
			local position = State.getPlayer(playerServerId, stateKeys.spawnPosition)
			if type(position) == 'table' and (position.spawnId == nil or position.spawnId ~= completedSpawnId) then
				pendingSpawn = position
			end
			if
				pendingSpawn ~= nil
				and Volia.Player.CharacterModels.genderByModel[State.getPlayer(playerServerId, stateKeys.model)] ~= nil
				and type(State.getPlayer(playerServerId, stateKeys.face)) == 'table'
				and type(State.getPlayer(playerServerId, stateKeys.hair)) == 'table'
				and appearanceStatus ~= 'loading'
			then
				TriggerEvent('volia:player:character:appearance-required')
				initialized = true
				break
			end
		end
		Wait(50)
	end
	if not initialized then
		Volia.Logger.error('Не отримано даних першого спавну протягом 30 секунд.')
		reportPreviewSpawnFailure(pendingSpawn)
	end
end)

AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then
		return
	end
	Spawn.reset()
	ClearFocus()
	local ped = PlayerPedId()
	if ped ~= 0 and DoesEntityExist(ped) and HasCollisionLoadedAroundEntity(ped) and not IsEntityWaitingForWorldCollision(ped) then
		FreezeEntityPosition(ped, false)
	end
end)

-- Server-selected medical recovery uses the existing spawnmanager and surface checks.
-- It does not rerun appearance/selection or choose a new location client-side.
function Spawn.recover(position,healthPercent,current,complete)
 if isSpawning or type(position)~='table'or not current()then return complete(false)end
 local attempt={id='medical',position=position};activeSpawn=attempt;isSpawning=true
 local function finish(ok)
  if attempt.finished then return end
  attempt.finished=true
  if activeSpawn==attempt then
   attempt.cancelled=not ok;activeSpawn=nil;isSpawning=false
   local ped=PlayerPedId()
   if DoesEntityExist(ped)and HasCollisionLoadedAroundEntity(ped)and not IsEntityWaitingForWorldCollision(ped)then FreezeEntityPosition(ped,false)end
  end
  complete(ok)
 end
 SetTimeout(15000,function()if not attempt.finished then finish(false)end end)
 local ok,failure=pcall(function()
  exports.spawnmanager:spawnPlayer({x=position.x,y=position.y,z=position.z,heading=position.heading,skipFade=true},function()
   if attempt.finished then return end
   if activeSpawn~=attempt or not current()then return finish(false)end
   local success,settled=pcall(settleSpawnOnGround,attempt)
   if not success or not settled or not current()then return finish(false)end
   SetEntityHealth(PlayerPedId(),Volia.Player.Injuries.Health.raw(healthPercent,GetEntityMaxHealth(PlayerPedId())))
   finish(true)
  end)
 end)
 if not ok then Volia.Logger.error('Medical spawn failed: '..tostring(failure));finish(false)end
end
