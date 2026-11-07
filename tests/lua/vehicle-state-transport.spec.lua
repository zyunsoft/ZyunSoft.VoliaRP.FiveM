local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env;local bag,writes={},{}
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');local S=e.Volia.Vehicle.State
-- Conservative MessagePack bound: float64 for every number, map32 for every
-- table (even arrays), str32 for every string. Actual Cfx encoding is smaller.
local function wireBound(value)
 local kind=type(value)
 if kind=='nil' or kind=='boolean' then return 1 end
 if kind=='number' then return 9 end
 if kind=='string' then return 5+#value end
 assert(kind=='table');local size=5
 for key,item in pairs(value)do size=size+wireBound(key)+wireBound(item)end
 return size
end
local maximum=0
e.Entity=function()return {state=setmetatable({set=function(_,key,value)
 assert(#key<=256 and wireBound(value)<=1000,('Oversized vehicle bag %s: %s'):format(key,wireBound(value)))
 maximum=math.max(maximum,wireBound(value));bag[key]=S.copy(value);writes[#writes+1]={key=key,value=S.copy(value)}
end},{__index=bag})}end
e.DoesEntityExist=function()return true end;e.GetEntityType=function()return 2 end;e.GetEntityModel=function()return 100 end
r.load('shared/vehicle/synchronization.lua');r.load('server/core/vehicle/state.lua')
local condition={engine=-3999.123,body=999.123,tank=-3999.123,oil=999.123,dirt=14.123,
 frontBumper=false,rearBumper=true,leftLight=false,rightLight=true,doors={},windows={},tyres={},wheels={},deformation={}}
for i=0,7 do condition.doors[#condition.doors+1]={index=i,broken=false,ratio=0.123};condition.windows[#condition.windows+1]={index=i,intact=false}end
for _,i in ipairs({0,1,2,3,4,5,6,7,45,47})do condition.tyres[#condition.tyres+1]={index=i,burst=true,onRim=false}end
for i=0,15 do condition.wheels[#condition.wheels+1]={index=i,health=-3999.123,broken=true}end
for i=1,27 do condition.deformation[i]={at={x=-49.123,y=49.123,z=49.123},value={x=-9.123,y=9.123,z=9.123}}end
local appearance={plate=string.rep('X',16),plateStyle=15,wheelType=20,windowTint=10,primary=255,secondary=255,pearl=255,wheelColor=255,
 dashboard=255,interior=255,customPrimary={255,255,255},customSecondary={255,255,255},neonColor={255,255,255},smokeColor={255,255,255},
 xenonColor=255,livery=255,roofLivery=255,tyresCanBurst=false,neon={false,true,false,true},mods={},extras={},toggles={}}
for i=0,49 do appearance.mods[#appearance.mods+1]={index=i,value=1000,variation=false}end
for i=17,22 do appearance.toggles[#appearance.toggles+1]={index=i,enabled=false}end
for i=0,20 do appearance.extras[#appearance.extras+1]={index=i,enabled=false}end
assert(S.valid('condition',condition) and S.valid('appearance',appearance))
assert(S.set(20,'condition',condition,'physics') and S.set(20,'appearance',appearance,'physics'))
assert(S.equal(S.get(20,'condition'),condition) and S.equal(S.get(20,'appearance'),appearance),'Transport roundtrip preserves every field and false value')
local dto=S.snapshot(20);assert(S.equal(dto.values.condition,condition) and S.equal(dto.values.appearance,appearance),'Service snapshots expose DTOs, not transport headers')
local count=#writes;S.set(20,'condition',condition,'physics');assert(#writes==count,'Unchanged data causes no replication')
local oldBag=S.copy(bag)
condition.body=800;S.set(20,'condition',condition,'physics')
assert(#writes==count+2,'A scalar health change publishes only one part and the header')
assert(writes[count+1].key==S.partKey('condition',1) and writes[count+2].key==S.key('condition'))
local newBag=S.copy(bag);local partKey=S.partKey('condition',1);local rootKey=S.key('condition')
bag=S.copy(oldBag);bag[partKey]=S.copy(newBag[partKey])
local value,ready=S.read(20,'condition');assert(value==nil and not ready,'Parts arriving before the header are not a mixed snapshot')
bag=S.copy(oldBag);bag[rootKey]=S.copy(newBag[rootKey])
value,ready=S.read(20,'condition');assert(value==nil and not ready,'Header arriving before parts waits for delivery')
bag=S.copy(newBag);value,ready=S.read(20,'condition');assert(ready and S.equal(value,condition))
condition.deformation={};S.set(20,'condition',condition,'physics');assert(#S.get(20,'condition').deformation==0,'Shortened lists do not retain old tail samples')
S.set(20,'condition',nil,'physics');assert(S.get(20,'condition')==nil)
for i in ipairs(S.fields.condition.parts)do assert(bag[S.partKey('condition',i)]==nil,'Clearing a section releases its parts')end
bag[rootKey]=S.copy(condition);count=#writes
assert(S.set(20,'condition',condition,'physics') and #writes>count and bag[rootKey].transport==1,'Identical legacy state migrates without waiting for another collision')
assert(S.equal(S.get(20,'condition'),condition),'Migration preserves legacy state')
S.set(20,'condition',{},'physics');assert(S.equal(S.get(20,'condition'),{}),'Empty section is distinct from absent section')
print(('PASS: bounded vehicle payloads (max conservative size %s bytes), lossless DTOs, sparse updates, delivery order, clearing and legacy migration'):format(maximum))
