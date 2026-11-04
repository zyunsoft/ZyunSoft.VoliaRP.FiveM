-- A local portrait projected into the existing rendered camera. Never creates,
-- moves or replaces a camera, and never changes the original player's visibility.
local Portrait = {}
Volia.Presentation.Portrait = Portrait
local active
local pose = Volia.Animations.Poses.neutralStanding
local function exists(entity) return entity and entity ~= 0 and DoesEntityExist(entity) end
local function finite(value) return type(value)=='number' and value==value and value~=math.huge and value~=-math.huge end
local function validBounds(bounds)
	if type(bounds)~='table' then return false end
	for _,key in ipairs({'x','y','width','height','aspect'}) do if not finite(bounds[key]) then return false end end
	return bounds.x>=0 and bounds.y>=0 and bounds.width>=0.01 and bounds.height>=0.01
		and bounds.x+bounds.width<=1.001 and bounds.y+bounds.height<=1.001 and bounds.aspect>=0.2 and bounds.aspect<=8
end
local function focusDistance()
	-- The foreground copy used to sit 55 cm from the lens and could be blurred by
	-- gameplay depth of field. Read the focus interval without changing any camera.
	local distance = 3.0
	local near, far = GetFinalRenderedCamNearDof(), GetFinalRenderedCamFarDof()
	if finite(near) and finite(far) and near >= 0 and far > near then
		local margin = math.min(0.5, (far - near) / 4)
		distance = math.max(near + margin, math.min(far - margin, distance))
	end
	return distance
end
local function holdPose(session)
	local animation = session.animation
	if not animation or not animation:isActive() then return false end
	animation:blockAmbient()
	animation:maintainAnimation()
	if not animation:isActive() then return false end
	animation:setAnimationProgress(pose.frame)
	animation:setPlaybackRate(pose.speed)
	return true
end
local function place(session)
	local bounds=session.bounds
	local camera=GetFinalRenderedCamCoord()
	local angles=GetFinalRenderedCamRot(2)
	local fov=GetFinalRenderedCamFov()
	if not finite(fov) or fov<=1 or fov>=179 then return false end
	local yaw,pitch,roll=math.rad(angles.z),math.rad(angles.x),math.rad(angles.y)
	local forward=vector3(-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch))
	local horizontal=vector3(math.cos(yaw),math.sin(yaw),0)
	local vertical=vector3(math.sin(yaw)*math.sin(pitch),-math.cos(yaw)*math.sin(pitch),math.cos(pitch))
	local right=horizontal*math.cos(roll)+vertical*math.sin(roll)
	local up=vertical*math.cos(roll)-horizontal*math.sin(roll)
	-- Uniform scale preserves the same NUI framing at the camera's focus distance.
	local distance=focusDistance()
	local halfHeight=distance*math.tan(math.rad(fov/2))
	local scale=math.min(2*halfHeight*bounds.height/session.height,
		2*halfHeight*bounds.aspect*bounds.width/session.width)*0.88
	local centre=camera+forward*distance
		+right*((bounds.x+bounds.width/2-0.5)*2*halfHeight*bounds.aspect)
		+up*((0.5-bounds.y-bounds.height/2)*2*halfHeight)
	local cosine,sine=math.cos(session.rotation),math.sin(session.rotation)
	local facing=(forward*(-cosine)+right*sine)*scale
	local side=(right*(-cosine)-forward*sine)*scale
	local top=up*scale
	local origin=centre-side*session.centre.x-facing*session.centre.y-top*session.centre.z
	SetEntityMatrix(session.clone,facing.x,facing.y,facing.z,side.x,side.y,side.z,top.x,top.y,top.z,origin.x,origin.y,origin.z)
	local light=centre-forward*math.min(1.0,distance*0.5)+up*(session.height*scale*0.4)+right*0.25
	DrawLightWithRange(light.x,light.y,light.z,235,244,255,math.max(1.2,session.height*scale*1.5),1.2)
	return true
end
function Portrait.isActive(owner)
	return active~=nil and active.owner==owner and exists(active.clone) and active.source==PlayerPedId()
end
function Portrait.stop(owner)
	local session=active
	if not session or owner and session.owner~=owner then return false end
	active=nil
	local function cleanup(callback)
		local ok, failure=pcall(callback)
		if not ok then Volia.Logger.error(('Помилка очищення рендера персонажа: %s'):format(tostring(failure))) end
	end
	if session.animation then cleanup(function() session.animation:release() end) end
	cleanup(function() if exists(session.clone) then DeleteEntity(session.clone) end end)
	return true
end
function Portrait.frame(owner,bounds)
	if not Portrait.isActive(owner) or not validBounds(bounds) then return false end
	active.bounds={x=bounds.x,y=bounds.y,width=bounds.width,height=bounds.height,aspect=bounds.aspect}
	return true
end
function Portrait.rotate(owner,delta)
	if not Portrait.isActive(owner) or not finite(delta) then return false end
	active.rotation=(active.rotation+math.max(-200,math.min(200,delta))*0.006)%(2*math.pi)
	return true
end
function Portrait.start(owner,ped,bounds)
	if type(owner)~='string' or not exists(ped) or not validBounds(bounds) then return false end
	if Portrait.isActive(owner) then return Portrait.frame(owner,bounds) end
	if active then return false end
	local clone=ClonePed(ped,false,false,false)
	if not exists(clone) then return false end
	local session={owner=owner,source=ped,clone=clone,rotation=0}
	active=session
	local ok,failure=xpcall(function()
		SetEntityAsMissionEntity(clone,true,true)
		SetEntityVisible(clone,false,false)
		SetEntityCollision(clone,false,false)
		SetEntityInvincible(clone,true)
		SetBlockingOfNonTemporaryEvents(clone,true)
		ClearPedTasksImmediately(clone)
		FreezeEntityPosition(clone,true)
		SetEntityAlwaysPrerender(clone,true)
		SetPedCanRagdoll(clone,false)
		SetPedCanHeadIk(clone,false)
		SetPedCanArmIk(clone,false)
		SetPedCanTorsoIk(clone,false)
		SetPedCanTorsoReactIk(clone,false)
		SetPedCanUseAutoConversationLookat(clone,false)
		local minimum,maximum=GetModelDimensions(GetEntityModel(clone))
		session.height=math.max(0.1,maximum.z-minimum.z)
		session.width=math.max(0.1,maximum.x-minimum.x)
		session.centre=(minimum+maximum)*0.5
		assert(Portrait.frame(owner,bounds) and place(session),'Portrait framing unavailable')
		session.animation=assert(Volia.Animations.acquire(clone,'portrait:'..owner),'Portrait animation unavailable')
	end,debug.traceback)
	if not ok then
		Portrait.stop(owner)
		Volia.Logger.error(('Не вдалося відкрити рендер персонажа: %s'):format(tostring(failure)))
		return false
	end
	CreateThread(function()
		local loaded, failure=pcall(function()
			local animation=session.animation
			if not animation:load('dict',pose.dictionary,function() return active==session and Portrait.isActive(owner) end) then return false end
			if active~=session or not Portrait.isActive(owner) then return false end
			if not animation:play(pose.dictionary,pose.name,nil,{flags=pose.flags,blendIn=8.0,blendOut=8.0}) then return false end
			return holdPose(session) and place(session)
		end)
		if active~=session then return end
		if not loaded or not failure then
			Volia.Logger.error(('Не вдалося застосувати позу рендера персонажа: %s'):format(tostring(failure)))
			Portrait.stop(owner); return
		end
		SetEntityVisible(clone,true,false)
		while active==session do
			if not Portrait.isActive(owner) then Portrait.stop(owner); break end
			local success,frameError=pcall(function()
				assert(holdPose(session),'Portrait pose unavailable')
				assert(place(session),'Portrait frame unavailable')
			end)
			if not success then
				Volia.Logger.error(('Помилка рендера персонажа: %s'):format(tostring(frameError)))
				Portrait.stop(owner); break
			end
			Wait(0)
		end
	end)
	return true
end
AddEventHandler('volia:player:character:loading',function() Portrait.stop() end)
AddEventHandler('volia:player:character:reset',function() Portrait.stop() end)
AddEventHandler('onClientResourceStop',function(resource) if resource==GetCurrentResourceName() then Portrait.stop() end end)
