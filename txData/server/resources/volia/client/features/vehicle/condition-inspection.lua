-- Explicit operator diagnostics. No polling, ownership requests or vehicle mutations.
-- The local baseline survives restart volia so a streamed-out clone can be compared.
local baselineKey = 'diagnostics:vehicle-condition:v1'
local function read(name, ...)
	local fn = _ENV[name]
	if type(fn) ~= 'function' then return nil end
	local ok, value = pcall(fn, ...)
	if ok then return value end
end
local function vector(value)
	return value and {x=value.x,y=value.y,z=value.z} or nil
end
local function inspect(vehicle)
	local owner = NetworkGetEntityOwner(vehicle)
	local result = {
		model=GetEntityModel(vehicle),networkId=NetworkGetNetworkIdFromEntity(vehicle),
		plate=read('GetVehicleNumberPlateText',vehicle),position=vector(GetEntityCoords(vehicle)),
		owner=owner and owner>=0 and GetPlayerServerId(owner) or nil,
		body=read('GetVehicleBodyHealth',vehicle),engine=read('GetVehicleEngineHealth',vehicle),
		brokenBones=read('GetVehicleNumberOfBrokenBones',vehicle),
		brokenOffBones=read('GetVehicleNumberOfBrokenOffBones',vehicle),
		frontBumper=read('IsVehicleBumperBrokenOff',vehicle,true),
		rearBumper=read('IsVehicleBumperBrokenOff',vehicle,false),
		doors={},windows={},deformation={},
	}
	for index=0,7 do
		local state=Volia.Vehicle.State
		local bone=state.doorBones[index]
		result.doors[#result.doors+1]={index=index,name=state.doorNames[index],bone=bone,
			boneIndex=bone and read('GetEntityBoneIndexByName',vehicle,bone) or nil,
			valid=read('GetIsDoorValid',vehicle,index),broken=read('IsVehicleDoorDamaged',vehicle,index),
			ratio=read('GetVehicleDoorAngleRatio',vehicle,index),available=state.hasIntactDoor(vehicle,index)}
		result.windows[#result.windows+1]={index=index,intact=read('IsVehicleWindowIntact',vehicle,index)}
	end
	local low, high = GetModelDimensions(result.model)
	local z = (low.z + high.z) / 2
	for _,x in ipairs({low.x,0.0,high.x}) do
		for _,y in ipairs({low.y,0.0,high.y}) do
			result.deformation[#result.deformation+1]={at={x=x,y=y,z=z},value=vector(read('GetVehicleDeformationAtPos',vehicle,x,y,z))}
		end
	end
	return result
end
RegisterNetEvent('volia:operator:vehicle-inspect',function()
	if source~=65535 and source~='65535' then return end
	if not Volia.UI.isScreenActive('game') then return end
	local ped = PlayerPedId()
	local vehicle = GetVehiclePedIsIn(ped,false)
	if vehicle==0 then
		local origin,closest=GetEntityCoords(ped),20.0^2
		for _,candidate in ipairs(GetGamePool('CVehicle')) do
			if DoesEntityExist(candidate) then
				local point=GetEntityCoords(candidate)
				local distance=(point.x-origin.x)^2+(point.y-origin.y)^2+(point.z-origin.z)^2
				if distance<closest then closest,vehicle=distance,candidate end
			end
		end
	end
	if vehicle==0 or not DoesEntityExist(vehicle) then
		return Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message='Поруч немає автомобіля. Підійдіть ближче або сядьте в нього.'}})
	end
	local current=inspect(vehicle)
	local encoded=GetResourceKvpString(baselineKey)
	local ok,previous=pcall(json.decode,encoded or '')
	if not ok or type(previous)~='table' then previous=nil end
	print('[Volia vehicle condition] '..json.encode({
		build=read('GetGameBuildNumber'),enhanced=read('IsGameEnhancedVersion'),
		previous=previous,current=current,
		sameIdentity=previous~=nil and previous.networkId==current.networkId and previous.model==current.model and previous.plate==current.plate,
	}))
	SetResourceKvp(baselineKey,json.encode(current))
	Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message='Стан авто записано у F8: [Volia vehicle condition]. Після перезапуску повторіть перевірку біля цього авто.'}})
end)
