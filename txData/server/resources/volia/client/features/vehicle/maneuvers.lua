local Vehicle, Menus = Volia.Vehicle, Volia.ContextMenus
local Maneuvers = {}
Vehicle.Maneuvers = Maneuvers
local active, releasing, stopped, lastOptions = nil, nil, false, ''
local dictionary, animation = 'missfinale_c2ig_11', 'pushcar_offcliff_m'
local function yes(value) return value == true or value == 1 end
local function elapsed(now, before) return (now-before) % 4294967296 end
local function held(control)
	return yes(IsControlPressed(0,control)) or yes(IsDisabledControlPressed(0,control))
end
local function flipNeeded(vehicle, upright)
	local ok, contact=pcall(IsVehicleOnAllWheels,vehicle)
	if not ok or (type(contact)~='boolean' and contact~=0 and contact~=1) then contact=nil
	else contact=yes(contact) end
	return Vehicle.needsFlip(upright or GetEntityUprightValue(vehicle),
		yes(IsThisModelACar(GetEntityModel(vehicle))),contact)
end
local placementJobs={}
local completedPlacements={}
RegisterNetEvent('volia:vehicle:maneuver:place-on-ground',function(networkId,model,sessionId,anchor)
	if source~=65535 and source~='65535' then return end
	if type(networkId)~='number' or type(model)~='number' or type(sessionId)~='string' then return end
	local vehicle=NetworkGetEntityFromNetworkId(networkId)
	if not vehicle or vehicle==0 or placementJobs[vehicle] then return end
	local completed=completedPlacements[sessionId]
	local placementOrigin=anchor or (completed and completed.origin) or GetEntityCoords(vehicle)
	if not placementOrigin or type(placementOrigin.x)~='number' or type(placementOrigin.y)~='number' or type(placementOrigin.z)~='number' then return end
	local function current()
		if stopped or not yes(DoesEntityExist(vehicle)) or not yes(IsEntityAVehicle(vehicle))
			or NetworkGetNetworkIdFromEntity(vehicle)~=networkId or GetEntityModel(vehicle)~=model
			or not yes(NetworkHasControlOfEntity(vehicle)) or yes(IsEntityInWater(vehicle))
			or GetEntitySpeed(vehicle)>1.5 then return false end
		local state=Entity(vehicle).state['volia:vehicle:maneuver']
		if type(state)~='table' or state.id~=sessionId or state.action~='flip' then return false end
		local player=GetPlayerFromServerId(state.player)
		if player==-1 then return false end
		local ped=GetPlayerPed(player)
		if not yes(DoesEntityExist(ped)) or yes(IsEntityDead(ped)) or yes(IsPedRagdoll(ped))
			or yes(IsPedInAnyVehicle(ped,true)) then return false end
		local a,b=GetEntityCoords(ped),placementOrigin
		return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2<=64
	end
	if not current() then return end
	if completed and completed.networkId==networkId and completed.model==model then
		TriggerServerEvent('volia:vehicle:maneuver:placed',networkId,sessionId,true)
		return
	end
	placementJobs[vehicle]=true
	CreateThread(function()
		local ok,result=xpcall(function()
			if not flipNeeded(vehicle) then
				-- A previous owner may have placed the vehicle before losing its acknowledgement.
				return type(anchor)=='table' and yes(IsVehicleOnAllWheels(vehicle))
			end
			local target,origin=Vehicle.findFlipPlacement(vehicle,current)
			if not target or not current() then return end
			local latest=GetEntityCoords(vehicle)
			if (latest.x-origin.x)^2+(latest.y-origin.y)^2+(latest.z-origin.z)^2>0.04 then return end
			if not flipNeeded(vehicle) then return end
			-- Apply the verified pose together on the owner, without disabling
			-- collision, freezing physics, or evicting passengers.
			SetEntityCoordsNoOffset(vehicle,target.x,target.y,target.z,false,false,true)
			SetEntityRotation(vehicle,0.0,0.0,target.heading,2,true)
			ActivatePhysics(vehicle)
			return true
		end,debug.traceback)
		placementJobs[vehicle]=nil
		if ok and result==true then
			local completed={networkId=networkId,model=model,origin=placementOrigin}
			completedPlacements[sessionId]=completed
			SetTimeout(5000,function()
				if completedPlacements[sessionId]==completed then completedPlacements[sessionId]=nil end
			end)
		end
		if current() then TriggerServerEvent('volia:vehicle:maneuver:placed',networkId,sessionId,ok and result==true) end
		if not ok then Volia.Logger.error(('Vehicle placement failed: %s'):format(tostring(result))) end
	end)
end)
local function notify(message)
	Volia.UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}})
end
local function available(vehicle, action, ped, ignoreActive)
	ped = ped or PlayerPedId()
	if stopped or releasing or (active and not ignoreActive) or not vehicle or vehicle==0 or not yes(DoesEntityExist(vehicle))
		or not yes(IsEntityAVehicle(vehicle)) or not Volia.Animations.isAvailable(ped)
		or (Volia.Player.Stance and Volia.Player.Stance.isActive())
		or GetEntitySpeed(vehicle)>1.5 or (action=='push' and GetPedInVehicleSeat(vehicle,-1)~=0)
		or not Menus.isTargetInRange(vehicle, Volia.UI.Contracts.reticles.interaction.maxDistance, 'bounds', ped)
		or not yes(HasEntityClearLosToEntity(ped, vehicle, 17)) then return false end
	if action=='flip' then
		local up=GetEntityUprightValue(vehicle)
		if type(up)~='number' or yes(IsEntityInWater(vehicle)) then return false end
		local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
		local height=GetEntityHeightAboveGround(vehicle)
		if not minimum or not maximum or type(height)~='number' or height~=height
			or height>math.max(1.5,maximum.z-minimum.z+0.5) then return false end
		return flipNeeded(vehicle,up)
	end
	local up=GetEntityUprightValue(vehicle)
	if type(up)~='number' then return false end
	if action=='push' and yes(IsEntityInAir(vehicle)) then
		-- Vehicles may be reported as airborne briefly while resting on a slope,
		-- obstacle or roof. Reject only when the body is above the nearby surface.
		local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
		local height=GetEntityHeightAboveGround(vehicle)
		if not minimum or not maximum or type(height)~='number' or height~=height
			or height>math.max(1.5,maximum.z-minimum.z+0.5) then return false end
	end
	if action=='push' then
		if up<0.75 or not yes(IsThisModelACar(GetEntityModel(vehicle))) then return false end
		local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
		local position=GetEntityCoords(ped)
		if not minimum or not maximum or not position then return false end
		local localPosition=GetOffsetFromEntityGivenWorldCoords(vehicle,position.x,position.y,position.z)
		return localPosition and type(localPosition.x)=='number' and type(localPosition.y)=='number'
			and localPosition.x>=minimum.x-0.5 and localPosition.x<=maximum.x+0.5
			and ((localPosition.y<=minimum.y+0.5 and localPosition.y>=minimum.y-3.0)
				or (localPosition.y>=maximum.y-0.5 and localPosition.y<=maximum.y+3.0))
	end
	return false
end
function Maneuvers.options(vehicle)
	if not vehicle or vehicle==0 or not yes(DoesEntityExist(vehicle)) then return nil end
	local id=NetworkGetNetworkIdFromEntity(vehicle)
	if not id or id<1 then return nil end
	if type(Entity)=='function' then
		local ok, busy=pcall(function() return Entity(vehicle).state['volia:vehicle:maneuver'] end)
		if ok and busy then return {networkId=id,flip=false,push=false} end
	end
	return {networkId=id, flip=available(vehicle,'flip'), push=available(vehicle,'push')}
end
local function sendEnd(session)
	if session.serverId then Volia.UI.requestServer('vehicle-maneuver-end',{sessionId=session.serverId},function() end) end
end
-- Releasing a collision-free attached ped requires both body clearance and a
-- clear path back to the car: a point beyond a thin wall is not a safe exit.
local function settlePed(session)
	local ped=session.ped
	if not (session.attached or session.relocated) or PlayerPedId()~=ped or not Volia.Animations.isAvailable(ped) then return end
	local origin=GetEntityCoords(ped)
	local candidates=session.relocated and {} or {origin}
	local reference
	if yes(DoesEntityExist(session.vehicle)) and GetEntityModel(session.vehicle)==session.model
		and NetworkGetNetworkIdFromEntity(session.vehicle)==session.networkId then
		local minimum,maximum=GetModelDimensions(session.model)
		local side=session.pushDirection or 1
		local edge=side==1 and minimum.y or maximum.y
		reference=GetOffsetFromEntityInWorldCoords(session.vehicle,0.0,edge+side*0.3,minimum.z+1.0)
		for _,offset in ipairs({{0,edge-side*0.45},{minimum.x-0.5,edge+side*0.6},
			{maximum.x+0.5,edge+side*0.6},{minimum.x-0.5,0},{maximum.x+0.5,0},{0,minimum.y-0.7},{0,maximum.y+0.7}}) do
			candidates[#candidates+1]=GetOffsetFromEntityInWorldCoords(session.vehicle,offset[1],offset[2],minimum.z+1.0)
		end
	end
	local function distance(point) return (point.x-origin.x)^2+(point.y-origin.y)^2+(point.z-origin.z)^2 end
	table.sort(candidates,function(a,b) return distance(a)<distance(b) end)
	local started=GetGameTimer()
	local shuttingDown=stopped or (type(GetResourceState)=='function' and GetResourceState(GetCurrentResourceName())=='stopping')
	local function current()
		return PlayerPedId()==ped and yes(DoesEntityExist(ped)) and Volia.Animations.isAvailable(ped)
			and Volia.UI.isScreenActive('game')
            and (not session.relocated or not Volia.Player.Actions or Volia.Player.Actions.allows('operation:vehicle-maneuver-begin'))
			and (not session.relocated or not stopped and yes(DoesEntityExist(session.vehicle))
				and GetEntityModel(session.vehicle)==session.model and NetworkGetNetworkIdFromEntity(session.vehicle)==session.networkId
				and not yes(IsPedInAnyVehicle(ped,true)) and not yes(IsPedRagdoll(ped)))
	end
	local function probe(handle)
		local waiting=GetGameTimer()
		repeat
			if not current() then return end
			local status,hit,point,normal=GetShapeTestResult(handle)
			if status==2 then return yes(hit),point,normal end
			if status==0 or shuttingDown then return end
			Volia.UI.blockGameplayControlsWithCamera()
			Wait(0)
		until elapsed(GetGameTimer(),waiting)>=80 or elapsed(GetGameTimer(),started)>=600
	end
	for _,candidate in ipairs(candidates) do
		if not current() or elapsed(GetGameTimer(),started)>=600 then return end
		local hit,ground,normal=probe(StartShapeTestLosProbe(candidate.x,candidate.y,candidate.z+0.5,
			candidate.x,candidate.y,candidate.z-2.0,17,ped,7))
		if hit and ground and (not normal or normal.z>=0.5) then
			local body=StartShapeTestCapsule(candidate.x,candidate.y,ground.z+0.4,
				candidate.x,candidate.y,ground.z+1.45,0.3,19,ped,7)
			local path=reference and StartShapeTestLosProbe(reference.x,reference.y,reference.z,
				candidate.x,candidate.y,ground.z+1.0,17,ped,7) or nil
			local blocked=probe(body)
			local pathBlocked=false
			if path then pathBlocked=probe(path) end
			if blocked==false and pathBlocked==false and current() then
				local targetZ=ground.z+1.0
				if (candidate.x-origin.x)^2+(candidate.y-origin.y)^2+(targetZ-origin.z)^2>0.01 then
					session.releasePosition={x=candidate.x,y=candidate.y,z=targetZ}
				end
				return
			end
		end
	end
end
local function finish(session, message)
	if active~=session then return end
	active=nil
	releasing=session
	-- Each owned state must be released even when another cleanup native fails.
	local function cleanup(callback)
		local ok,err=xpcall(callback,debug.traceback)
		if not ok then Volia.Logger.error(('Vehicle cleanup failed: %s'):format(tostring(err))) end
	end
	cleanup(function()
		if session.approaching and yes(DoesEntityExist(session.ped)) then
			ClearPedTasks(session.ped)
			session.approaching = false
		end
	end)
	cleanup(function() if session.gameId then Volia.Minigames.cancel(session.gameId) end end)
	cleanup(function()
		if session.attached and yes(DoesEntityExist(session.vehicle))
			and NetworkGetNetworkIdFromEntity(session.vehicle)==session.networkId and GetEntityModel(session.vehicle)==session.model
			and yes(NetworkHasControlOfEntity(session.vehicle)) and GetPedInVehicleSeat(session.vehicle,-1)==0 then
			SetVehicleSteerBias(session.vehicle,0.0)
			SetVehicleSteeringAngle(session.vehicle,0.0)
			if session.handbrake and GetEntitySpeed(session.vehicle)<0.2 then SetVehicleHandbrake(session.vehicle,true) end
		end
	end)
	cleanup(function() if session.scope then session.scope:release() end end)
	cleanup(function() settlePed(session) end)
	cleanup(function()
		if session.attached and yes(DoesEntityExist(session.ped)) and yes(IsEntityAttachedToEntity(session.ped,session.vehicle)) then
			DetachEntity(session.ped,true,true)
		end
	end)
	cleanup(function()
		local position=session.releasePosition
		if position and PlayerPedId()==session.ped and Volia.Animations.isAvailable(session.ped) then
			SetEntityCoordsNoOffset(session.ped,position.x,position.y,position.z,true,true,true)
			SetEntityVelocity(session.ped,0.0,0.0,0.0)
		end
	end)
	cleanup(function()
		if session.attached and yes(DoesEntityExist(session.ped)) then
			SetEntityCollision(session.ped, session.collisionDisabledBefore ~= true, true)
		end
	end)
	cleanup(function() sendEnd(session) end)
	cleanup(function() if session.releaseInput then session.releaseInput();session.releaseInput=nil end end)
	if releasing==session then releasing=nil end
	if message then notify(message) end
end
RegisterNetEvent('volia:vehicle:maneuver:cancel',function(sessionId)
	if source~=65535 and source~='65535' then return end
	if active and active.serverId==sessionId then finish(active) end
end)
local function valid(session)
	return active==session and PlayerPedId()==session.ped and Volia.UI.isScreenActive('game')
		and yes(DoesEntityExist(session.vehicle)) and NetworkGetNetworkIdFromEntity(session.vehicle)==session.networkId
		and GetEntityModel(session.vehicle)==session.model
		and Volia.Animations.isAvailable(session.ped) and (not session.scope or session.scope:isActive())
end
local function control(session)
	local started=GetGameTimer()
	while valid(session) and not yes(NetworkHasControlOfEntity(session.vehicle)) and elapsed(GetGameTimer(),started)<2000 do
		NetworkRequestControlOfEntity(session.vehicle);Wait(0)
	end
	return valid(session) and yes(NetworkHasControlOfEntity(session.vehicle))
end
local function startFlip(session)
	local token={}
	session.releaseInput=Volia.UI.acquireGameplayInput(token)
	if not session.releaseInput then return finish(session,'Керування персонажем недоступне.') end
	local p, v = GetEntityCoords(session.ped), GetEntityCoords(session.vehicle)
	SetEntityHeading(session.ped, GetHeadingFromVector_2d(v.x-p.x,v.y-p.y))
	if not session.scope:play(dictionary,animation,nil,{flags=1,blendIn=2.0,blendOut=3.0}) then return finish(session,'Анімація недоступна.') end
	local started=GetGameTimer()
	while valid(session) and Volia.UI.isGameplayInputAvailable(token)
		and not yes(IsEntityPlayingAnim(session.ped,dictionary,animation,3)) and elapsed(GetGameTimer(),started)<1500 do
		Volia.UI.blockGameplayControlsWithCamera()
		if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322)) then Volia.UI.consumePausePress();return finish(session) end
		Wait(0)
	end
	if not valid(session) or not Volia.UI.isGameplayInputAvailable(token)
		or not yes(IsEntityPlayingAnim(session.ped,dictionary,animation,3)) then return finish(session,'Не вдалося почати перевертання.') end
	session.releaseInput();session.releaseInput=nil
	session.gameId=Volia.Minigames.start('button-mash',{control=51,title='Перевернути транспорт',
		description='Швидко натискайте',minimum=0,maximum=100,initial=0,increment=12,decay=15,timeout=20},function(result)
			session.gameId=nil
			if active~=session then return end
			if result~='success' then return finish(session, result=='failure' and 'Не вдалося перевернути транспорт.' or nil) end
			local commitToken={}
			session.releaseInput=Volia.UI.acquireGameplayInput(commitToken)
			if not session.releaseInput then return finish(session,'Керування персонажем недоступне.') end
			CreateThread(function()
				local waiting=GetGameTimer()
				while active==session do
					if not valid(session) or not Volia.UI.isGameplayInputAvailable(commitToken) then return finish(session) end
					if elapsed(GetGameTimer(),waiting)>=Vehicle.flipPlacementTimeoutMilliseconds+3000 then return finish(session,'Сервер не підтвердив перевертання.') end
					Volia.UI.blockGameplayControlsWithCamera()
					Wait(0)
				end
			end)
			CreateThread(function()
				if not valid(session) or not available(session.vehicle,'flip',session.ped,true) then
					return finish(session,'Не вдалося безпечно перевернути транспорт.')
				end
				Volia.UI.requestServer('vehicle-maneuver-flip',{sessionId=session.serverId},function(response)
					if active~=session then return end
					if type(response)~='table' or not response.ok then return finish(session,type(response)=='table' and response.error or 'Не вдалося перевернути транспорт.') end
					session.relocated=response.relocated==true
					finish(session)
				end)
			end)
		end)
	if not session.gameId then return finish(session,'Не вдалося запустити мінігру.') end
	CreateThread(function()
		while active==session and session.gameId do
			if not valid(session) or not available(session.vehicle,'flip',session.ped,true) then return finish(session) end
			session.scope:maintainAnimation()
			Wait(0)
		end
	end)
end
local function cancelPushRequested(session)
	local context=Vehicle.entryControl
	-- The press that opened the action belongs to the menu until released.
	if not held(context) then session.cancelArmed=true end
	if session.cancelArmed and yes(IsDisabledControlJustPressed(0,context)) then
		Volia.UI.consumeGameplayControl(context,500)
		return true
	end
	if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322)) then
		Volia.UI.consumePausePress()
		return true
	end
	return false
end
-- Find the selected end surface around hand height; unusual models can have a bumper
-- or protruding extras beyond the point where the character actually pushes.
local function pushOffset(session, minimum, maximum)
	local vehicle=session.vehicle
	local side=session.pushDirection
	local edge=side==1 and minimum.y or maximum.y
	local surface=edge
	local height=minimum.z+1.15
	local from=GetOffsetFromEntityInWorldCoords(vehicle,0.0,edge-side*1.5,height)
	local to=GetOffsetFromEntityInWorldCoords(vehicle,0.0,side==1 and maximum.y or minimum.y,height)
	local probe=StartShapeTestLosProbe(from.x,from.y,from.z,to.x,to.y,to.z,2,session.ped,7)
	local started=GetGameTimer()
	while valid(session) and Volia.UI.isGameplayInputAvailable(session.inputToken) and elapsed(GetGameTimer(),started)<400 do
		Volia.UI.blockGameplayControlsWithCamera()
		if cancelPushRequested(session) then
			return nil
		end
		local status,hit,position,_,entity=GetShapeTestResult(probe)
		if status==0 then break end
		if status==2 then
			if yes(hit) and entity==vehicle and position then
				local localPoint=GetOffsetFromEntityGivenWorldCoords(vehicle,position.x,position.y,position.z)
				if localPoint and type(localPoint.y)=='number' and localPoint.y==localPoint.y then
					surface=side==1 and math.max(minimum.y,math.min(minimum.y+0.6,localPoint.y))
						or math.min(maximum.y,math.max(maximum.y-0.6,localPoint.y))
				end
			end
			break
		end
		Wait(0)
	end
	return surface-side*0.8
end
local function startPush(session)
	if not control(session) then return finish(session,'Не вдалося отримати керування транспортом.') end
	local minimum,maximum=GetModelDimensions(GetEntityModel(session.vehicle))
	if not minimum or not maximum or maximum.y-minimum.y>14 or maximum.x-minimum.x>5 then return finish(session,'Цей транспорт неможливо безпечно штовхати.') end
	local token={}
	session.releaseInput=Volia.UI.acquireGameplayInput(token)
	if not session.releaseInput then return finish(session,'Керування персонажем недоступне.') end
	session.inputToken=token
	local origin=GetEntityCoords(session.ped)
	local localPosition=GetOffsetFromEntityGivenWorldCoords(session.vehicle,origin.x,origin.y,origin.z)
	session.pushDirection=localPosition.y>(minimum.y+maximum.y)/2 and -1 or 1
	local facing=session.pushDirection==1 and 0.0 or 180.0
	local offset=pushOffset(session,minimum,maximum)
	if not offset or not valid(session) or not Volia.UI.isGameplayInputAvailable(token) then return finish(session) end
	local destination=GetOffsetFromEntityInWorldCoords(session.vehicle,0.0,offset,minimum.z+1.0)
	local position=GetEntityCoords(session.ped)
	local d=(position.x-destination.x)^2+(position.y-destination.y)^2+(position.z-destination.z)^2
	if d>9 then return finish(session,'Підійдіть ближче до передньої або задньої частини транспорту.') end
	if d>1.2 then
		session.approaching = true
		TaskGoStraightToCoord(session.ped,destination.x,destination.y,destination.z,1.0,4000,GetEntityHeading(session.vehicle)+facing,0.25)
		local started=GetGameTimer()
		while valid(session) and Volia.UI.isGameplayInputAvailable(token) and elapsed(GetGameTimer(),started)<4000 do
			Volia.UI.blockGameplayControlsWithCamera()
			if cancelPushRequested(session) then return finish(session) end
			position=GetEntityCoords(session.ped)
			if (position.x-destination.x)^2+(position.y-destination.y)^2+(position.z-destination.z)^2<1.2 then
				ClearPedTasks(session.ped)
				session.approaching = false
				break
			end
			Wait(0)
		end
		if not valid(session) or not Volia.UI.isGameplayInputAvailable(token) or elapsed(GetGameTimer(),started)>=4000 then
			return finish(session,'Не вдалося підійти до транспорту.')
		end
	end
	if not available(session.vehicle,'push',session.ped,true) or not control(session) then return finish(session,'Транспорт більше недоступний.') end
	local collisionStateOk, collisionDisabled = pcall(GetEntityCollisionDisabled, session.ped)
	session.collisionDisabledBefore = collisionStateOk and yes(collisionDisabled) or false
	AttachEntityToEntity(session.ped,session.vehicle,0,0.0,offset,minimum.z+1.0,0.0,0.0,facing,false,false,false,true,2,true)
	session.attached=true
	SetEntityCollision(session.ped,false,false)
	if not session.scope:play(dictionary,animation,nil,{flags=1,blendIn=2.0,blendOut=3.0}) then return finish(session,'Анімація недоступна.') end
	local animationStarted=GetGameTimer()
	while valid(session) and Volia.UI.isGameplayInputAvailable(token)
		and not yes(IsEntityPlayingAnim(session.ped,dictionary,animation,3)) and elapsed(GetGameTimer(),animationStarted)<1500 do
		Volia.UI.blockGameplayControlsWithCamera()
		if cancelPushRequested(session) then return finish(session) end
		Wait(0)
	end
	if not valid(session) or not Volia.UI.isGameplayInputAvailable(token) or not yes(IsEntityAttachedToEntity(session.ped,session.vehicle))
		or not yes(IsEntityPlayingAnim(session.ped,dictionary,animation,3)) then return finish(session,'Не вдалося почати штовхання.') end
	Volia.UI.requestServer('vehicle-maneuver-push-ready',{sessionId=session.serverId},function(response)
		if active~=session then return end
		if type(response)~='table' or not response.ok then return finish(session,type(response)=='table' and response.error or 'Штовхання недоступне.') end
		if response.allowed==false then return finish(session) end
		session.ready=true
	end)
	session.handbrake=yes(GetVehicleHandbrake(session.vehicle))
	local commandedSpeed=GetEntitySpeedVector(session.vehicle,true).y
	local previous,checkAt,waiting,moving,steering=GetGameTimer(),GetGameTimer(),false,nil,0.0
	local wasColliding,previousDirection=false,0
	session.scope:setPlaybackRate(0.05)
	while valid(session) and session.releaseInput and Volia.UI.isGameplayInputAvailable(session.inputToken)
		and yes(NetworkHasControlOfEntity(session.vehicle)) and yes(IsEntityAttachedToEntity(session.ped,session.vehicle)) do
		Volia.UI.blockGameplayControlsWithCamera()
		if cancelPushRequested(session) then return finish(session) end
		if GetPedInVehicleSeat(session.vehicle,-1)~=0 or GetEntityUprightValue(session.vehicle)<0.75
			or yes(IsEntityInWater(session.vehicle)) or GetEntitySpeed(session.vehicle)>Vehicle.pushSprintSpeed+1.2
			or (yes(IsEntityInAir(session.vehicle)) and GetEntityHeightAboveGround(session.vehicle)>1.5) then return finish(session) end
		local velocity=GetEntityVelocity(session.vehicle)
		local previousVelocity=session.lastVelocity
		local colliding=yes(HasEntityCollidedWithAnything(session.vehicle))
		if previousVelocity and colliding
			and (velocity.x-previousVelocity.x)^2+(velocity.y-previousVelocity.y)^2+(velocity.z-previousVelocity.z)^2>9 then
			return finish(session)
		end
		session.lastVelocity=velocity
		local now=GetGameTimer()
		if not session.ready and elapsed(now,checkAt)>=6000 then return finish(session,'Сервер не підтвердив штовхання.') end
		if waiting and elapsed(now,checkAt)>=5000 then return finish(session,'Втрачено зв’язок із сервером.') end
		if session.ready and not waiting and elapsed(now,checkAt)>=1500 then
			waiting=true;checkAt=now
			Volia.UI.requestServer('vehicle-maneuver-check',{sessionId=session.serverId},function(response)
				waiting=false
				if active==session and (type(response)~='table' or not response.ok) then finish(session,'Штовхання припинено: умови змінилися.') end
			end)
		end
		local movement=session.ready and ((held(32) and 1 or 0)-(held(33) and 1 or 0)) or 0
		local direction=movement*session.pushDirection
		local advancing=direction~=0
		local sprinting=advancing and held(21) and Volia.Player.Sprint.canSprint(session.ped)
		local animationRate=advancing and (sprinting and 1.3 or 1.0) or 0.05
		if animationRate ~= moving then session.scope:setPlaybackRate(animationRate);moving=animationRate end
		session.scope:maintainAnimation()
		local frame=math.min(0.1,elapsed(now,previous)/1000)
		local target=session.ready and ((held(34) and 1 or 0)
			- (held(35) and 1 or 0))*session.pushDirection or 0
		local step=frame*Vehicle.pushSteeringRate
		steering=steering+math.max(-step,math.min(step,target-steering))
		if session.ready then
			SetVehicleSteerBias(session.vehicle,steering)
			SetVehicleSteeringAngle(session.vehicle,steering*Vehicle.pushSteeringAngle)
		end
		local speed=GetEntitySpeed(session.vehicle)
		if advancing and not yes(IsEntityInAir(session.vehicle)) then
			SetVehicleHandbrake(session.vehicle,false)
			local targetSpeed=(sprinting and Vehicle.pushSprintSpeed or Vehicle.pushSpeed)*direction
			if movement<0 then targetSpeed=targetSpeed*0.5 end
			local acceleration=sprinting and Vehicle.pushSprintAcceleration or Vehicle.pushAcceleration
			-- Integrate the requested speed, not the speed after each physics tick's
			-- drag. Contact blocks acceleration only toward the obstacle;
			-- moving away must still overcome static friction.
			local forwardSpeed=GetEntitySpeedVector(session.vehicle,true).y
			local reset=colliding and not wasColliding
			if colliding then
				local ok,normal=pcall(GetCollisionNormalOfLastHitForEntity,session.vehicle)
				if ok and normal and type(normal.x)=='number' and type(normal.y)=='number'
					and type(normal.z)=='number' and math.abs(normal.z)<0.5 then
					local heading=math.rad(GetEntityHeading(session.vehicle))
					local contact=(-math.sin(heading)*normal.x+math.cos(heading)*normal.y)*direction
					reset=reset or contact < -0.1
				end
			end
			if reset or direction~=previousDirection then commandedSpeed=forwardSpeed end
			commandedSpeed=commandedSpeed+math.max(-acceleration*frame,
				math.min(acceleration*frame,targetSpeed-commandedSpeed))
			-- Steering follows distance travelled: no pivoting against an obstacle.
			if math.abs(steering)>0.01 and speed>0.1 then
				local wheelbase=math.max(2.0,(maximum.y-minimum.y)*0.6)
				local turn=math.deg(forwardSpeed/wheelbase*math.tan(math.rad(steering*Vehicle.pushSteeringAngle)))*frame
				local maxTurn=Vehicle.pushTurnRate*frame
				local rotation=GetEntityRotation(session.vehicle,2)
				SetEntityRotation(session.vehicle,rotation.x,rotation.y,rotation.z+math.max(-maxTurn,math.min(maxTurn,turn)),2,true)
			end
			-- Preserve vertical velocity from gravity and terrain contacts.
			local velocity=GetEntityVelocity(session.vehicle)
			local heading=math.rad(GetEntityHeading(session.vehicle))
			SetEntityVelocity(session.vehicle,-math.sin(heading)*commandedSpeed,math.cos(heading)*commandedSpeed,velocity.z)
		else
			-- Releasing W leaves momentum to physics and drops stored acceleration.
			commandedSpeed=GetEntitySpeedVector(session.vehicle,true).y
		end
		wasColliding,previousDirection=colliding,direction
		previous=now
		Wait(0)
	end
	if active==session then finish(session,'Штовхання припинено.') end
end
local function run(session)
	local started=GetGameTimer()
	while active==session and not Volia.UI.isGameplayInputAvailable() and elapsed(GetGameTimer(),started)<3000 do Wait(0) end
	if not valid(session) or not Volia.UI.isGameplayInputAvailable() or not available(session.vehicle,session.action,session.ped,true) then return finish(session) end
	if type(DoesAnimDictExist)=='function' and not yes(DoesAnimDictExist(dictionary)) then return finish(session,'Анімація недоступна.') end
	if type(DoesAnimExist)=='function' and not yes(DoesAnimExist(dictionary,animation)) then return finish(session,'Анімація недоступна.') end
	session.scope=Volia.Animations.acquire(session.ped,'vehicle-maneuver',function() if active==session then finish(session) end end)
	if not session.scope then return finish(session,'Інша дія персонажа ще триває.') end
	if not session.scope:load('dict',dictionary,function() return valid(session) end) then return finish(session,'Анімацію не завантажено.') end
	if session.action=='flip' then startFlip(session) else startPush(session) end
end

Volia.UI.callback('vehicle-maneuver-start',function(data,done)
	local vehicle=Menus.activeTarget('target-vehicle')
	local action=type(data)=='table' and data.action or nil
	local networkId=type(data)=='table' and data.networkId or nil
	if (action~='flip' and action~='push') or not vehicle or type(networkId)~='number'
		or NetworkGetNetworkIdFromEntity(vehicle)~=networkId or not available(vehicle,action) then
		return done({ok=false,error='Транспорт або дія більше недоступні.'})
	end
	local session={ped=PlayerPedId(),vehicle=vehicle,networkId=networkId,model=GetEntityModel(vehicle),action=action}
	active=session
	local deadline=SetTimeout(10000,function() if active==session and not session.serverId then finish(session);done({ok=false,error='Сервер не підтвердив дію.'}) end end)
	Volia.UI.requestServer('vehicle-maneuver-begin',{networkId=networkId,action=action},function(response)
		if active~=session then
			if type(response)=='table' and response.sessionId then session.serverId=response.sessionId;sendEnd(session) end
			return
		end
		ClearTimeout(deadline)
		if type(response)=='table' and response.cooldown then active=nil;Volia.Cooldowns.notifyBlocked();return done({ok=true,cooldown=true}) end
		if type(response)~='table' or not response.ok or type(response.sessionId)~='string' then
			active=nil;return done({ok=false,error=type(response)=='table' and response.error or 'Дія недоступна.'})
		end
		session.serverId=response.sessionId
		done({ok=true})
		CreateThread(function()
			local ok,err=xpcall(function() run(session) end,debug.traceback)
			if not ok then Volia.Logger.error(('Vehicle maneuver failed: %s'):format(tostring(err)));finish(session,'Дію з транспортом перервано.') end
		end)
	end)
end)


CreateThread(function()
	while not stopped do
		local vehicle=Menus.activeTarget('target-vehicle')
		local options=vehicle and Maneuvers.options(vehicle) or nil
		local signature=options and ('%s:%s:%s'):format(options.networkId,tostring(options.flip),tostring(options.push)) or ''
		if signature~=lastOptions then
			lastOptions=signature
			Volia.UI.send({type='ui:vehicle-maneuver-options',payload=options or {active=false}})
		end
		Wait(250)
	end
end)
AddEventHandler('volia:player:character:loading',function() if active then finish(active) end end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName() then return end
 stopped=true
 if active then finish(active) end
 -- A shutdown may interrupt the pending collision probes. Restore owned state
 -- synchronously before the runtime removes their coroutine.
 if releasing then
  local session=releasing
  if session.attached and yes(DoesEntityExist(session.ped)) then
   pcall(DetachEntity,session.ped,true,true)
   pcall(SetEntityCollision,session.ped,session.collisionDisabledBefore~=true,true)
  end
  if session.releaseInput then pcall(session.releaseInput);session.releaseInput=nil end
  pcall(sendEnd,session)
  releasing=nil
 end
end)
