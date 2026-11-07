-- Native serialization/application is centralized here. Gameplay features never
-- serialize their own competing copies of the vehicle for the future service.
local State=Volia.Vehicle.State
local Native={};State.Native=Native
local function yes(value)return value==true or value==1 end
local doorNatives={GetIsDoorValid=true,IsVehicleDoorDamaged=true,GetVehicleDoorAngleRatio=true,
	SetVehicleDoorBroken=true,SetVehicleDoorOpen=true,SetVehicleDoorShut=true,SetVehicleDoorControl=true}
local function arguments(name,...)
	if not doorNatives[name] then return ... end
	local entity,index=...
	if not State.integer(index,0,7)then return ... end
	return entity,math.floor(index),select(3,...)
end
local function read(name,...)
	local fn=_ENV[name];if type(fn)~='function' then return nil end
	local ok,a,b,c=pcall(fn,arguments(name,...));if ok then return a,b,c end
end
local function write(name,...)
	local fn=_ENV[name];if type(fn)=='function' then return pcall(fn,arguments(name,...)) end
	return false
end
local function scalar(value)
	if type(value)~='number' or value~=value or math.abs(value)==math.huge then return nil end
	return math.floor(value*1000+0.5)/1000
end
local function vector(value)return value and {x=scalar(value.x),y=scalar(value.y),z=scalar(value.z)}end
local function color(name,vehicle)
	local r,g,b=read(name,vehicle);if r and g and b then return {r,g,b} end
end
function Native.fuel(vehicle)
	local current=scalar(read('GetVehicleFuelLevel',vehicle))
	local capacity=scalar(read('GetVehicleHandlingFloat',vehicle,'CHandlingData','fPetrolTankVolume'))
	if current and capacity and capacity>=current and capacity>0 then return {current=current,capacity=capacity} end
end
function Native.condition(vehicle)
	local result={doors={},windows={},tyres={},wheels={},deformation={}}
	for field,name in pairs({engine='GetVehicleEngineHealth',body='GetVehicleBodyHealth',tank='GetVehiclePetrolTankHealth',oil='GetVehicleOilLevel',dirt='GetVehicleDirtLevel'}) do
		result[field]=scalar(read(name,vehicle))
	end
	local front,rear=read('IsVehicleBumperBrokenOff',vehicle,true),read('IsVehicleBumperBrokenOff',vehicle,false)
	if front~=nil then result.frontBumper=yes(front) end
	if rear~=nil then result.rearBumper=yes(rear) end
	local left,right=read('GetIsLeftVehicleHeadlightDamaged',vehicle),read('GetIsRightVehicleHeadlightDamaged',vehicle)
	if left~=nil then result.leftLight=yes(left)end;if right~=nil then result.rightLight=yes(right)end
	for index=0,7 do
		if State.doorExists(vehicle,index) then
			local broken=read('IsVehicleDoorDamaged',vehicle,index)
			if broken~=nil then result.doors[#result.doors+1]={index=index,broken=yes(broken),ratio=scalar(read('GetVehicleDoorAngleRatio',vehicle,index))} end
		end
		local intact=read('IsVehicleWindowIntact',vehicle,index)
		if intact~=nil then result.windows[#result.windows+1]={index=index,intact=yes(intact)} end
	end
	for _,index in ipairs({0,1,2,3,4,5,6,7,45,47}) do
		local burst,rim=read('IsVehicleTyreBurst',vehicle,index,false),read('IsVehicleTyreBurst',vehicle,index,true)
		if burst~=nil and rim~=nil then result.tyres[#result.tyres+1]={index=index,burst=yes(burst),onRim=yes(rim)} end
	end
	local wheels=read('GetVehicleNumberOfWheels',vehicle)
	if State.integer(wheels,0,16) then
		for index=0,wheels-1 do
			local health,broken=scalar(read('GetVehicleWheelHealth',vehicle,index)),read('IsVehicleWheelBrokenOff',vehicle,index)
			local item={index=index,health=health};if broken~=nil then item.broken=yes(broken)end
			result.wheels[#result.wheels+1]=item
		end
	end
	local low,high=read('GetModelDimensions',GetEntityModel(vehicle))
	if low and high then
		for _,x in ipairs({low.x,0.0,high.x}) do
			for _,y in ipairs({low.y,0.0,high.y}) do
				for _,z in ipairs({(low.z+high.z)/2,high.z}) do
					local at=vector({x=x,y=y,z=z});local value=vector(read('GetVehicleDeformationAtPos',vehicle,at.x,at.y,at.z))
					if value then result.deformation[#result.deformation+1]={at=at,value=value} end
				end
			end
		end
	end
	return State.valid('condition',result) and result or nil
end
function Native.equipment(vehicle)
	local result={}
	local ok,lights,high=read('GetVehicleLightsState',vehicle)
	if yes(ok)then result.lights=yes(lights);result.highBeams=yes(high)end
	local siren=read('IsVehicleSirenOn',vehicle);if siren~=nil then result.siren=yes(siren)end
	if yes(read('IsVehicleAConvertible',vehicle,false))then result.roof=read('GetConvertibleRoofState',vehicle)end
	if yes(read('DoesVehicleHaveLandingGear',vehicle))then result.landingGear=read('GetLandingGearState',vehicle)end
	return State.valid('equipment',result) and result or nil
end
function Native.appearance(vehicle)
	local result={mods={},toggles={},extras={}}
	for field,name in pairs({plate='GetVehicleNumberPlateText',plateStyle='GetVehicleNumberPlateTextIndex',wheelType='GetVehicleWheelType',windowTint='GetVehicleWindowTint',
		dashboard='GetVehicleDashboardColor',interior='GetVehicleInteriorColor',xenonColor='GetVehicleXenonLightsColor',livery='GetVehicleLivery',roofLivery='GetVehicleRoofLivery'}) do result[field]=read(name,vehicle) end
	result.primary,result.secondary=read('GetVehicleColours',vehicle)
	result.pearl,result.wheelColor=read('GetVehicleExtraColours',vehicle)
	local primary,secondary=read('GetIsVehiclePrimaryColourCustom',vehicle),read('GetIsVehicleSecondaryColourCustom',vehicle)
	if primary~=nil then result.customPrimary=yes(primary) and color('GetVehicleCustomPrimaryColour',vehicle) or false end
	if secondary~=nil then result.customSecondary=yes(secondary) and color('GetVehicleCustomSecondaryColour',vehicle) or false end
	result.neonColor=color('GetVehicleNeonLightsColour',vehicle);result.smokeColor=color('GetVehicleTyreSmokeColor',vehicle)
	local canBurst=read('GetVehicleTyresCanBurst',vehicle);if canBurst~=nil then result.tyresCanBurst=yes(canBurst) end
	local neon={};for index=0,3 do local value=read('IsVehicleNeonLightEnabled',vehicle,index);if value~=nil then neon[#neon+1]=yes(value)end end
	if #neon==4 then result.neon=neon end
	for index=0,49 do
		if index>=17 and index<=22 then
			local value=read('IsToggleModOn',vehicle,index);if value~=nil then result.toggles[#result.toggles+1]={index=index,enabled=yes(value)}end
		else
			local value=read('GetVehicleMod',vehicle,index)
			if value~=nil then result.mods[#result.mods+1]={index=index,value=value,variation=yes(read('GetVehicleModVariation',vehicle,index))}end
		end
	end
	for index=0,20 do
		if yes(read('DoesExtraExist',vehicle,index)) then result.extras[#result.extras+1]={index=index,enabled=yes(read('IsVehicleExtraTurnedOn',vehicle,index))} end
	end
	return State.valid('appearance',result) and result or nil
end
function Native.applyAppearance(vehicle,value)
	write('SetVehicleModKit',vehicle,0)
	for field,name in pairs({plate='SetVehicleNumberPlateText',plateStyle='SetVehicleNumberPlateTextIndex',wheelType='SetVehicleWheelType',windowTint='SetVehicleWindowTint',
		dashboard='SetVehicleDashboardColor',interior='SetVehicleInteriorColor',xenonColor='SetVehicleXenonLightsColor',livery='SetVehicleLivery',roofLivery='SetVehicleRoofLivery',tyresCanBurst='SetVehicleTyresCanBurst'}) do
		if value[field]~=nil then write(name,vehicle,value[field]) end
	end
	if value.primary and value.secondary then write('SetVehicleColours',vehicle,value.primary,value.secondary)end
	if value.pearl and value.wheelColor then write('SetVehicleExtraColours',vehicle,value.pearl,value.wheelColor)end
	for _,side in ipairs({'Primary','Secondary'}) do
		local rgb=value['custom'..side]
		if rgb==false then write('ClearVehicleCustom'..side..'Colour',vehicle)
		elseif rgb then write('SetVehicleCustom'..side..'Colour',vehicle,rgb[1],rgb[2],rgb[3])end
	end
	for field,name in pairs({neonColor='SetVehicleNeonLightsColour',smokeColor='SetVehicleTyreSmokeColor'}) do
		local rgb=value[field];if rgb then write(name,vehicle,rgb[1],rgb[2],rgb[3])end
	end
	for index,enabled in ipairs(value.neon or {})do write('SetVehicleNeonLightEnabled',vehicle,index-1,enabled)end
	for _,mod in ipairs(value.mods or {})do write('SetVehicleMod',vehicle,mod.index,mod.value,mod.variation==true)end
	for _,mod in ipairs(value.toggles or {})do write('ToggleVehicleMod',vehicle,mod.index,mod.enabled)end
	-- Extras may auto-repair the vehicle. Set them before condition restoration.
	for _,extra in ipairs(value.extras or {})do
		if yes(read('IsVehicleExtraTurnedOn',vehicle,extra.index))~=extra.enabled then
			write('SetVehicleAutoRepairDisabled',vehicle,true)
			write('SetVehicleExtra',vehicle,extra.index,not extra.enabled)
			write('SetVehicleAutoRepairDisabled',vehicle,false)
		end
	end
end
local function length(value)return math.sqrt(value.x^2+value.y^2+value.z^2)end
function Native.applyCondition(vehicle,value,valid,repair)
	if not valid()then return false end
	if repair then write('SetVehicleFixed',vehicle);write('SetVehicleDeformationFixed',vehicle)end
	for field,name in pairs({engine='SetVehicleEngineHealth',body='SetVehicleBodyHealth',tank='SetVehiclePetrolTankHealth',oil='SetVehicleOilLevel',dirt='SetVehicleDirtLevel'})do
		if value[field]~=nil then write(name,vehicle,value[field])end
	end
	-- GTA has no arbitrary mesh setter. Reconstruct missing dents incrementally,
	-- with a hard work budget; never feed the approximation back as a new collision.
	local budget=64
	for pass=1,8 do
		local changed=false
		for _,sample in ipairs(value.deformation or {})do
			if not valid() then return false end
			local at=sample.at;local target=length(sample.value)
			local current=read('GetVehicleDeformationAtPos',vehicle,at.x,at.y,at.z)
			if current and target>0.025 and length(current)+0.015<target and budget>0 then
				-- Keep health unchanged around each synchronous native application,
				-- so a real collision during a yielded frame is not later healed.
				local engine,body,tank=read('GetVehicleEngineHealth',vehicle),read('GetVehicleBodyHealth',vehicle),read('GetVehiclePetrolTankHealth',vehicle)
				write('SetVehicleDamage',vehicle,at.x,at.y,at.z,40.0+pass*5.0,40.0+pass*5.0,true)
				if engine then write('SetVehicleEngineHealth',vehicle,engine)end
				if body then write('SetVehicleBodyHealth',vehicle,body)end
				if tank then write('SetVehiclePetrolTankHealth',vehicle,tank)end
				budget=budget-1;changed=true;Wait(0)
			end
		end
		if not changed or budget==0 then break end
	end
	if not valid() then return false end
	for _,door in ipairs(value.doors or {})do
		-- Old snapshots may contain unmapped aliases. Never replay their damage
		-- or angle onto an unrelated regular door.
		if State.doorBones[door.index] and State.doorExists(vehicle,door.index) then
			if door.broken then
				if not yes(read('IsVehicleDoorDamaged',vehicle,door.index))then write('SetVehicleDoorBroken',vehicle,door.index,true)end
			elseif door.ratio~=nil and State.hasIntactDoor(vehicle,door.index) then
				local current=read('GetVehicleDoorAngleRatio',vehicle,door.index)
				if current==nil or math.abs(current-door.ratio)>0.01 then
					if door.ratio<=0.01 then write('SetVehicleDoorShut',vehicle,door.index,true)
					elseif door.ratio>=0.99 then write('SetVehicleDoorOpen',vehicle,door.index,false,true)
					else write('SetVehicleDoorControl',vehicle,door.index,1,door.ratio)end
				end
			end
		end
	end
	for _,window in ipairs(value.windows or {})do
		if not window.intact then write('SmashVehicleWindow',vehicle,window.index)end
	end
	for _,tyre in ipairs(value.tyres or {})do
		if tyre.burst then write('SetVehicleTyreBurst',vehicle,tyre.index,tyre.onRim,tyre.onRim and 1000.0 or 100.0)end
	end
	for _,wheel in ipairs(value.wheels or {})do
		if wheel.health~=nil then write('SetVehicleWheelHealth',vehicle,wheel.index,wheel.health)end
		if wheel.broken and not yes(read('IsVehicleWheelBrokenOff',vehicle,wheel.index))then write('BreakOffVehicleWheel',vehicle,wheel.index,false,true,false,false)end
	end
	return true
end
function State.applyEngine(vehicle,running,instantly)
	SetVehicleEngineOn(vehicle,running,instantly,true)
	SetVehicleKeepEngineOnWhenAbandoned(vehicle,true)
end
function Native.applySimple(vehicle,name,value)
	if value==nil then return end
	if name=='engineRunning' then State.applyEngine(vehicle,value,true)
	elseif name=='lockStatus' then write('SetVehicleDoorsLocked',vehicle,value)
	elseif name=='fuel' then write('SetVehicleFuelLevel',vehicle,value.current)
	elseif name=='radio' then write('SetVehRadioStation',vehicle,value)
	elseif name=='doorMotion' and not value.task and State.hasIntactDoor(vehicle,value.index) then
		if value.open then write('SetVehicleDoorOpen',vehicle,value.index,false,false)
		else write('SetVehicleDoorShut',vehicle,value.index,false)end
	elseif name=='equipment' then
		-- Switches are native state; do not permanently force lights over GTA controls.
		if value.lights~=nil then write('SetVehicleLights',vehicle,value.lights and 3 or 4)end
		if value.highBeams~=nil then write('SetVehicleFullbeam',vehicle,value.highBeams)end
		if value.siren~=nil then write('SetVehicleSiren',vehicle,value.siren)end
		if value.roof~=nil then write((value.roof==1 or value.roof==2 or value.roof==6) and 'LowerConvertibleRoof' or 'RaiseConvertibleRoof',vehicle,true)end
		if value.landingGear~=nil and value.landingGear~=5 then write('ControlLandingGear',vehicle,(value.landingGear==0 or value.landingGear==3)and 0 or 3)end
	end
end
