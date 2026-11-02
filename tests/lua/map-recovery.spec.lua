local Runtime=dofile('tests/lua/runtime.lua')
local function client(hidden)
 local r=Runtime.new();local e=r.env
 local s={hidden=hidden,paused=false,expanded=false,full=false,calls={}}
 e.GetCurrentResourceName=function()return 'volia-assets'end
 e.PlayerPedId=function()return 1 end
 e.DoesEntityExist=function()return false end
 e.NetworkIsSessionStarted=function()return true end
 e.IsRadarHidden=function()return s.hidden end
 e.IsPauseMenuActive=function()return s.paused end
 e.IsBigmapActive=function()return s.expanded end
 e.IsBigmapFull=function()return s.full end
 e.SetUseIslandMap=function()end
 e.SetBigmapActive=function(expanded,full)
  s.expanded,s.full=expanded,full
  s.calls[#s.calls+1]={expanded=expanded,full=full}
 end
 assert(loadfile('txData/server/resources/volia-assets/client/core/map.lua','t',e))()
 return r,e,s
end

local r,e,s=client(true)
r.advance(300)
assert(#s.calls==0,'Character selection must not refresh a hidden minimap')
r.emit('playerSpawned',0);r.emit('volia:player:character:spawned',0);r.advance(200)
assert(#s.calls==0,'Spawn recovery waits for radar visibility')
s.hidden=false;r.advance(102)
assert(#s.calls==2 and s.calls[1].expanded and not s.expanded and not s.full,
 'First visible frame rebuilds the normal minimap without needing Z')
local count=#s.calls;r.advance(1000)
assert(#s.calls==count,'Stable gameplay does not repeatedly toggle the minimap')

for _,mode in ipairs({'expanded','full','normal'})do
 assert(e.Volia.Map.cycleDisplayMode()==mode)
 r.advance(2);count=#s.calls
 r.emit('volia:player:character:spawned',0);r.advance(102)
 assert(#s.calls==count+2 and e.Volia.Map.getDisplayMode()==mode,
  'Character respawn retains the selected display mode: '..mode)
end

-- OOC only changes visibility; it must never trigger a one-frame bigmap toggle.
for _,mode in ipairs({'expanded','full','normal'})do
 assert(e.Volia.Map.cycleDisplayMode()==mode)
 r.advance(2);count=#s.calls
 s.hidden=true;r.advance(400);s.hidden=false;r.advance(300)
 assert(#s.calls==count and e.Volia.Map.getDisplayMode()==mode,
  'Closing OOC restores visibility without rebuilding or changing the radar mode: '..mode)
end

s.paused=true;r.advance(100);count=#s.calls
r.emit('playerSpawned',0);r.advance(200)
assert(#s.calls==count,'The pause map defers native minimap recovery')
s.paused=false;r.advance(102)
assert(#s.calls==count+2,'Leaving pause completes the deferred refresh')

local r2,e2,s2=client(false)
r2.advance(0)
assert(s2.expanded and e2.Volia.Map.getDisplayMode()=='normal',
 'The transient expanded native state is not published as the selected mode')
assert(e2.Volia.Map.cycleDisplayMode()=='expanded','Z during recovery cycles from the logical mode')
r2.advance(2)
assert(s2.expanded and not s2.full,'Recovery preserves a Z press during its one-frame refresh')
local secondCount=#s2.calls
r.emit('volia:player:character:spawned',0);r.advance(102);r2.advance(102)
assert(#s2.calls==secondCount,'One client spawning does not toggle another client radar')

local r3,e3,s3=client(false)
r3.advance(0);r3.emit('onClientResourceStop',0,'volia-assets')
count=#s3.calls;r3.advance(200)
assert(#s3.calls==count and not s3.expanded and not s3.full,
 'Pending recovery cannot restore a mode after resource shutdown')
print('PASS: automatic spawn radar recovery, hidden/pause deferral, Z mode retention, independent clients, idle cost and shutdown')
