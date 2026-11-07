local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local pressed=false;local vehicle=10;local focus=false
e.GetVehicleClass=function()return 0 end
local noop=function()end
e.SetNuiFocus=function(value)focus=value end
e.DisplayRadar,e.SetFrontendActive,e.DisableFrontendThisFrame,e.DisableAllControlActions,e.DisableControlAction=noop,noop,noop,noop,noop
e.IsPauseMenuActive,e.GetPauseMenuState=function()return 0 end,function()return 0 end
e.IsFrontendReadyForControl=function()return false end
e.PlayerPedId=function()return 1 end
e.IsEntityDead,e.IsPlayerSwitchInProgress=function()return 0 end,function()return 0 end
e.DoesEntityExist=function()return 1 end
e.IsPedInAnyVehicle=function()return vehicle~=0 and 1 or 0 end
e.GetVehiclePedIsIn=function()return vehicle end
e.GetEntityModel=function()return 123 end
e.NetworkGetNetworkIdFromEntity=function()return 44 end
e.GetVehicleMaxNumberOfPassengers=function()return 3 end
e.GetPedInVehicleSeat=function(_,seat)return seat==-1 and 1 or 0 end
e.IsPedAPlayer=function()return 1 end
e.IsDisabledControlJustPressed=function(_,control)return control==244 and pressed end
e.IsDisabledControlJustReleased,e.IsDisabledControlPressed=function()return 0 end,function()return 0 end
e.RegisterCommand,e.RegisterKeyMapping=noop,noop
e.GetHashKey=function()return 123 end
e.GetControlInstructionalButton=function()return 't_M' end
e.Volia.Player.Spawn={isSpawning=function()return false end}
e.json={encode=function()return 'context' end}
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
r.load('client/core/ui/control-labels.lua')
r.load('client/core/ui/page-scope.lua');r.load('client/core/ui/screens.lua');r.load('client/core/ui/key-bindings.lua')
r.load('client/core/context-menu/registry.lua');r.load('client/features/context-menu/personal.lua')
r.load('client/features/vehicle/seats.lua');r.load('client/features/vehicle/presentation.lua');r.load('client/features/vehicle/seat-transfers.lua')
r.callbacks['ui-ready']({version=e.Volia.UI.Contracts.version,sessionId='vehicle',screenIds={'game','character-selection','character-creation','photo-studio'}},function()end)
r.emit('volia:ui:screen:changed',0,{id='game',data={}},1);r.advance(2)
pressed=true;r.advance(1);pressed=false
local message
for _,value in ipairs(r.sent)do if value.type=='ui:context-menu' and value.payload.allowed then message=value end end
assert(message and message.payload.presentation=='strip' and message.payload.menuId=='vehicle-interior','Native Interaction Menu opens interior strip')
assert(#message.payload.context.seats==4 and message.payload.context.networkId==44)
for index,label in ipairs({'Водійське місце','Переднє пасажирське місце','Заднє ліве місце','Заднє праве місце'}) do
	assert(message.payload.context.seats[index].label==label)
end
e.GetVehicleClass=function()return 15 end
assert(e.Volia.Vehicle.Seats.label(10,-1)=='Місце пілота')
assert(e.Volia.Vehicle.Seats.label(10,1)=='Пасажирське місце 2')
e.GetVehicleClass=function()return 8 end
assert(e.Volia.Vehicle.Seats.label(10,0)=='Пасажирське місце')
e.GetVehicleClass=function()return 0 end
assert(e.Volia.Vehicle.Seats.label(10,7)=='Пасажирське місце 8')
assert(not focus,'Interior menu must never capture focus')
assert(e.Volia.ContextMenus.canAct('vehicle-interior'))
print('PASS: native M routes through real personal feature, seat context, controls and strip lifecycle')
