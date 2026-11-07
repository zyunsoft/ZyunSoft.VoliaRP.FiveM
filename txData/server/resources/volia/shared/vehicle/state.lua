-- One catalogue for vehicle state. State bags are a transport, not the service DTO.
-- Separate sections avoid retransmitting paint/mods on every signal or damage change.
local State = { version=1, fields={} }
Volia.Vehicle.State = State
local function number(value, low, high)
	return type(value)=='number' and value==value and value>=low and value<=high
end
local function integer(value, low, high) return number(value,low,high) and value%1==0 end
local function boolean(value) return type(value)=='boolean' end
local function text(value, max) return type(value)=='string' and #value<=max end
local function object(value, fields)
	if type(value)~='table' then return false end
	for key,item in pairs(value) do if not fields[key] or not fields[key](item) then return false end end
	return true
end
local function list(value, max, check)
	if type(value)~='table' or #value>max then return false end
	local count=0
	for key,item in pairs(value) do
		count=count+1
		if not integer(key,1,max) or not check(item) then return false end
	end
	return count==#value
end
local function vector(value, bound)
	return type(value)=='table' and number(value.x,-bound,bound) and number(value.y,-bound,bound) and number(value.z,-bound,bound)
		and object(value,{x=function()return true end,y=function()return true end,z=function()return true end})
end
State.number, State.integer, State.vector = number, integer, vector
function State.copy(value)
	if type(value)~='table' then return value end
	local result={};for key,item in pairs(value) do result[key]=State.copy(item) end;return result
end
function State.equal(a,b)
	if type(a)~=type(b) then return false end
	if type(a)~='table' then return a==b end
	for key,value in pairs(a) do if not State.equal(value,b[key]) then return false end end
	for key in pairs(b) do if a[key]==nil then return false end end
	return true
end
local function range(low,high) return function(value)return number(value,low,high)end end
local function int(low,high) return function(value)return integer(value,low,high)end end
local rgb=function(value) return list(value,3,int(0,255)) and #value==3 end
local conditionFields={
	repairRevision=int(1,2147483647),
	engine=range(-4000,1000),body=range(0,1000),tank=range(-4000,1000),oil=range(0,1000),dirt=range(0,15),
	frontBumper=boolean,rearBumper=boolean,leftLight=boolean,rightLight=boolean,
	wheels=function(value)return list(value,16,function(item)
		return object(item,{index=int(0,15),health=range(-4000,1000),broken=boolean}) and item.index~=nil
	end)end,
	doors=function(value)return list(value,8,function(item)
		return object(item,{index=int(0,7),broken=boolean,ratio=range(0,1)}) and item.index~=nil and item.broken~=nil
	end)end,
	windows=function(value)return list(value,8,function(item)
		return object(item,{index=int(0,7),intact=boolean}) and item.index~=nil and item.intact~=nil
	end)end,
	tyres=function(value)return list(value,10,function(item)
		return object(item,{index=function(v)return integer(v,0,7) or v==45 or v==47 end,burst=boolean,onRim=boolean})
			and item.index~=nil and item.burst~=nil and item.onRim~=nil
	end)end,
	deformation=function(value)return list(value,27,function(item)
		return object(item,{at=function(v)return vector(v,50)end,value=function(v)return vector(v,10)end})
			and item.at~=nil and item.value~=nil
	end)end,
}
local appearanceFields={
	plate=function(v)return text(v,16)end,plateStyle=int(0,15),wheelType=int(0,20),windowTint=int(-1,10),
	primary=int(0,255),secondary=int(0,255),pearl=int(0,255),wheelColor=int(0,255),dashboard=int(0,255),interior=int(0,255),
	customPrimary=function(v)return v==false or rgb(v)end,customSecondary=function(v)return v==false or rgb(v)end,
	neonColor=rgb,smokeColor=rgb,xenonColor=int(-1,255),livery=int(-1,255),roofLivery=int(-1,255),
	tyresCanBurst=boolean,
	mods=function(v)return list(v,50,function(item)return object(item,{index=int(0,49),value=int(-1,1000),variation=boolean})
		and item.index~=nil and item.value~=nil end)end,
	toggles=function(v)return list(v,6,function(item)return object(item,{index=int(17,22),enabled=boolean}) and item.index~=nil and item.enabled~=nil end)end,
	extras=function(v)return list(v,21,function(item)return object(item,{index=int(0,20),enabled=boolean}) and item.index~=nil and item.enabled~=nil end)end,
	neon=function(v)return list(v,4,boolean) and #v==4 end,
}
local function define(name, validate, transient)
	State.fields[name]={key='volia:vehicle:'..name,validate=validate,persistent=not transient}
end
define('engineRunning',boolean)
define('lockStatus',int(0,10))
define('signals',function(v)return v=='off' or v=='left' or v=='right' or v=='hazards'end)
define('alarm',function(v)return object(v,{id=function(s)return text(s,96)end,expiresAt=int(0,4102444800)}) and v.id~=nil and v.expiresAt~=nil end)
define('fuel',function(v)return object(v,{current=range(0,10000),capacity=range(0,10000)}) and v.current~=nil and v.capacity~=nil and v.current<=v.capacity end)
define('radio',function(v)return text(v,64) and v:match('^[%w_]+$')~=nil end)
define('doorMotion',function(v)return object(v,{id=function(s)return text(s,96)end,index=int(0,7),open=boolean,task=boolean})
	and v.id~=nil and v.index~=nil and v.open~=nil end,true)
define('condition',function(v)return object(v,conditionFields)end)
define('appearance',function(v)return object(v,appearanceFields)end)
define('equipment',function(v)return object(v,{lights=boolean,highBeams=boolean,siren=boolean,roof=int(0,6),landingGear=function(v)return v==0 or v==1 or v==3 or v==4 or v==5 end})end)
define('placement',function(v)return object(v,{position=function(p)return vector(p,100000)end,rotation=function(p)return vector(p,360)end,bucket=int(0,2147483647)})
	and v.position~=nil and v.rotation~=nil and v.bucket~=nil end)
-- Interaction leases belong to the live entity, never to a parked vehicle in DB.
define('maneuver',function(v)return object(v,{id=function(s)return text(s,96)end,player=int(1,65535),action=function(s)return s=='push' or s=='flip'end,
	handbrakeDriver=function(s)return object(s,{player=int(1,65535),held=boolean})end})end,true)
function State.key(name) assert(State.fields[name],'Unknown vehicle state: '..tostring(name));return State.fields[name].key end
function State.valid(name,value)
	return State.fields[name]~=nil and (value==nil or State.fields[name].validate(value))
end
-- Bounded transport parts; service DTOs retain their original readable shape.
-- Six deformation samples and ten mods per part fit below 1000 MessagePack bytes.
State.fields.condition.parts={
	{fields={'repairRevision','engine','body','tank','oil','dirt','frontBumper','rearBumper','leftLight','rightLight'}},
	{list='doors',first=1,count=8},{list='windows',first=1,count=8},{list='tyres',first=1,count=10},
	{list='wheels',first=1,count=8},{list='wheels',first=9,count=8},
}
State.fields.appearance.parts={
	{fields={'plate','plateStyle','wheelType','windowTint','primary','secondary','pearl','wheelColor','dashboard','interior',
		'customPrimary','customSecondary','neonColor','smokeColor','xenonColor','livery','roofLivery','tyresCanBurst','neon'}},
	{list='toggles',first=1,count=6},
}
for first=1,27,6 do State.fields.condition.parts[#State.fields.condition.parts+1]={list='deformation',first=first,count=6} end
for first=1,50,10 do State.fields.appearance.parts[#State.fields.appearance.parts+1]={list='mods',first=first,count=10} end
for first=1,21,7 do State.fields.appearance.parts[#State.fields.appearance.parts+1]={list='extras',first=first,count=7} end
function State.partKey(name,index)return State.key(name)..':'..index end
function State.split(name,value)
	local result={}
	for index,part in ipairs(State.fields[name].parts)do
		local data={}
		for _,field in ipairs(part.fields or {})do data[field]=State.copy(value[field])end
		if part.list and value[part.list]~=nil then
			local items={};data[part.list]=items
			for i=part.first,math.min(#value[part.list],part.first+part.count-1)do items[#items+1]=State.copy(value[part.list][i])end
		end
		result[index]=data
	end
	return result
end
-- ready=false means replication is in flight, not an absent/repaired section.
function State.read(entity,name)
	local bag=Entity(entity).state;local header=bag[State.key(name)]
	local parts=State.fields[name].parts
	if not parts then return header,true end
	if header==nil then
		-- Parts can precede the first commit marker. They do not describe an absent section.
		for index in ipairs(parts)do if bag[State.partKey(name,index)]~=nil then return nil,false end end
		return nil,true
	end
	if type(header)~='table' then return nil,false end
	if header.transport==nil then return header,true end
	if header.transport~=1 or type(header.versions)~='table' or #header.versions~=#parts then return nil,false end
	local result={}
	for index,part in ipairs(parts)do
		local chunk=bag[State.partKey(name,index)]
		if type(chunk)~='table' or not integer(header.versions[index],1,2147483647)
			or chunk.revision~=header.versions[index] or type(chunk.data)~='table' then return nil,false end
		for _,field in ipairs(part.fields or {})do result[field]=State.copy(chunk.data[field])end
		if part.list and chunk.data[part.list]~=nil then
			if type(chunk.data[part.list])~='table' or #chunk.data[part.list]>part.count then return nil,false end
			result[part.list]=result[part.list] or {}
			for _,item in ipairs(chunk.data[part.list])do result[part.list][#result[part.list]+1]=State.copy(item)end
		end
	end
	if not State.valid(name,result)then return nil,false end
	return result,true
end
function State.get(entity,name)
	local value=State.read(entity,name);return value
end
-- Seat/door mapping is shared by entry and extraction. A model without a door
-- is not evidence that a locked door has been torn off.
State.doorBones={ [0]='door_dside_f',[1]='door_pside_f',[2]='door_dside_r',[3]='door_pside_r',[4]='bonnet',[5]='boot' }
function State.doorExists(entity,index)
	if not integer(index,0,7)then return false end
	index=math.floor(index) -- JSON/state bags may contain 1.0; natives require integer slots.
	local bone=State.doorBones[index]
	-- A native accepting an index does not prove a distinct physical panel.
	-- Unmapped slots (6/7) can alias a regular door on some vehicles.
	if not bone then return false end
	if type(GetEntityBoneIndexByName)=='function' and GetEntityBoneIndexByName(entity,bone)>=0 then return true end
	if type(GetIsDoorValid)=='function' then
		local valid=GetIsDoorValid(entity,index);return valid==true or valid==1
	end
	return false
end
local function doorDamage(entity,index)
	if type(IsVehicleDoorDamaged)=='function' and type(GetIsDoorValid)=='function' then
		index=math.floor(index)
		local broken=IsVehicleDoorDamaged(entity,index)
		if State.doorExists(entity,index) then
			if broken==true or broken==1 then return true end
			if broken==false or broken==0 then return false end
		end
		return nil
	end
	local condition=State.get(entity,'condition')
	for _,door in ipairs(condition and condition.doors or {})do
		if door.index==index then return door.broken==true end
	end
	return nil
end
function State.hasIntactDoor(entity,index)
	return integer(index,0,7) and State.doorBones[index]~=nil and doorDamage(entity,index)==false
end
State.doorNames={ [0]='Передні ліві двері',[1]='Передні праві двері',[2]='Задні ліві двері',[3]='Задні праві двері',
	[4]='Капот',[5]='Багажник',[6]='Додаткова панель 1',[7]='Додаткова панель 2' }
function State.door(entity,index)
	if not integer(index,0,7)then return nil end
	local condition=State.get(entity,'condition')
	for _,door in ipairs(condition and condition.doors or {})do if door.index==index then return door end end
end
function State.isDoorMissing(entity,seat)
	if not integer(seat,-1,2) then return false end
	return doorDamage(entity,seat+1)==true
end
function State.canAccessSeat(entity,seat)
	local ok,status=pcall(GetVehicleDoorLockStatus,entity)
	return ok and (status==0 or status==1 or State.isDoorMissing(entity,seat))
end
function State.validateSnapshot(value,model)
	if type(value)~='table' or value.version~=State.version or value.model~=model or type(value.values)~='table' then return false end
	for name,item in pairs(value.values) do
		if not State.fields[name] or not State.fields[name].persistent or not State.valid(name,item) then return false end
	end
	return true
end
