local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local health,inVehicle,hudVisible=110,false,true
local hudChanges,disabled,wheel=0,0,0
e.PlayerPedId=function()return 1 end
e.GetEntityHealth=function()return health end
e.IsPedInAnyVehicle=function()return inVehicle end
e.GetCurrentResourceName=function()return 'volia-assets'end
e.DisplayHud=function(visible)
 assert(visible==false,'The custom interface intentionally disables the native HUD')
 hudVisible=visible;hudChanges=hudChanges+1
end
e.DisplayRadar=function()error('Screen manager owns radar visibility')end
e.HideHudComponentThisFrame=function()error('Do not replace the global HUD policy with per-component suppression')end
e.DisableControlAction=function(_,_,value)assert(value);disabled=disabled+1 end
e.HudWeaponWheelIgnoreSelection=function()wheel=wheel+1 end
assert(loadfile('txData/server/resources/volia-assets/client/features/interface/controls.lua','t',e))()
r.advance(1)
assert(not hudVisible and hudChanges==1)
-- txAdmin's installed heal handler restores raw entity HP to maximum.
health=200;r.advance(100)
assert(not hudVisible and hudChanges==1,'Healing preserves the native HUD policy; screens still own radar visibility')
inVehicle=true;r.advance(2)
assert(disabled>0 and wheel>0,'Weapon-wheel input remains suppressed in vehicles')
r.emit('playerSpawned',0)
assert(not hudVisible and hudChanges==2,'Spawn preserves the custom HUD policy')
local count=disabled
r.emit('onClientResourceStop',0,'volia-assets');r.advance(100)
assert(disabled==count,'Input suppression stops with its resource')
print('PASS: custom HUD policy survives healing/spawn, no component overrides, screen-owned radar and control cleanup')
