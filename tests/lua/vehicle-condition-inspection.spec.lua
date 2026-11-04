local Runtime=dofile('tests/lua/runtime.lua')
local saved,encoded,reports={}, {}, {}
local sequence=0
local codec={
 encode=function(value)sequence=sequence+1;local key='json:'..sequence;encoded[key]=value;return key end,
 decode=function(key)assert(encoded[key]);return encoded[key]end,
}
local function boot(broken)
 local r=Runtime.new();local e=r.env
 e.json=codec
 r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
 e.GetEntityBoneIndexByName=function(_,name)return name=='boot' and 23 or -1 end
 e.GetVehicleDoorAngleRatio=function()return 0 end
 e.Volia.UI={isScreenActive=function()return true end,send=function(message)r.sent[#r.sent+1]=message end}
 e.PlayerPedId=function()return 1 end
 e.GetVehiclePedIsIn=function()return 10 end
 e.DoesEntityExist=function()return true end
 e.NetworkGetEntityOwner=function()return 0 end
 e.GetPlayerServerId=function()return 7 end
 e.GetEntityModel=function()return 123 end
 e.NetworkGetNetworkIdFromEntity=function()return 42 end
 e.GetEntityCoords=function()return {x=1,y=2,z=3}end
 e.GetVehicleNumberPlateText=function()return 'TEST' end
 e.GetVehicleBodyHealth=function()return broken and 500 or 1000 end
 e.GetIsDoorValid=function()return true end
 e.IsVehicleDoorDamaged=function(_,index)return broken and index==0 end
 e.IsVehicleWindowIntact=function()return not broken end
 e.IsVehicleBumperBrokenOff=function()return broken end
 e.GetModelDimensions=function()return {x=-1,y=-2,z=-0.5},{x=1,y=2,z=1}end
 e.GetVehicleDeformationAtPos=function()return {x=broken and 0.3 or 0,y=0,z=0}end
 e.GetResourceKvpString=function(key)return saved[key]end
 e.SetResourceKvp=function(key,value)saved[key]=value end
 e.print=function(message)reports[#reports+1]=encoded[message:match('(json:%d+)$')]end
 r.load('client/features/vehicle/condition-inspection.lua')
 return r,e
end
local r,e=boot(true)
local handler=r.handlers['volia:operator:vehicle-inspect'][1]
e.source=1;handler();assert(#reports==0 and next(saved)==nil,'Untrusted client events cannot trigger inspection')
e.source=65535;handler()
assert(#reports==1 and reports[1].previous==nil and not reports[1].sameIdentity)
assert(reports[1].current.doors[1].broken and reports[1].current.frontBumper and #reports[1].current.deformation==9)
assert(next(r.timers)==nil,'Inspection does not add a background polling loop')
r,e=boot(false);e.source=65535;r.handlers['volia:operator:vehicle-inspect'][1]()
assert(#reports==2 and reports[2].sameIdentity and reports[2].previous.doors[1].broken and not reports[2].current.doors[1].broken,
 'A fresh resource runtime reads the durable before-restart baseline')
assert(reports[2].previous.deformation[1].value.x==0.3 and reports[2].current.deformation[1].value.x==0)
print('PASS: operator-only read-only vehicle inspection, bounded samples and restart baseline comparison')

assert(reports[2].current.doors[6].bone=='boot' and reports[2].current.doors[6].boneIndex==23 and reports[2].current.doors[6].available)
assert(not reports[2].current.doors[8].available,'Diagnostic validity is separate from menu eligibility')
