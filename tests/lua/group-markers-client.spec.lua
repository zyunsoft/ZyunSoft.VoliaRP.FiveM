local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('shared/player/groups.lua')
local visible=true;local id='one';local count,removed,colors=0,0,0
 e.Volia.Player.CharacterSession={getId=function()return id end}
 e.Volia.UI.isScreenActive=function()return true end;e.Volia.UI.isGameplayHudVisible=function()return visible end
 e.Volia.UI.send=function(message)r.sent[#r.sent+1]=message end
 e.IsPauseMenuActive=function()return false end;e.PlayerPedId=function()return 1 end
 e.GetEntityCoords=function()return {x=0,y=0,z=0}end;e.GetGameplayCamRot=function()return {z=0}end
 e.GetPlayerFromServerId=function()return -1 end
 e.GetScreenCoordFromWorldCoord=function()return 1,0.5,0.5 end
 e.AddBlipForCoord=function()count=count+1;return count end;e.RemoveBlip=function()removed=removed+1 end
 e.SetBlipColour=function()colors=colors+1 end
 local noop=function()end
 e.SetBlipSprite,e.SetBlipScale,e.SetBlipAsShortRange,e.BeginTextCommandSetBlipName,e.AddTextComponentString,e.EndTextCommandSetBlipName,e.SetBlipCoords=noop,noop,noop,noop,noop,noop,noop
r.load('client/features/groups/controller.lua')
local function receive(character,source,radar,kind,ttl)
 r.emit('volia:groups:markers',source,{characterId=character,markers={{id='one',kind=kind or 'member',publicId=2,point={x=10,y=0,z=0},color='#112233',radar=radar,hud=true,compass=true,remainingMs=ttl}}})
end
receive('one',2,true);r.advance(1);assert(count==0,'Ignore untrusted client event')
receive('old',65535,true);r.advance(201);assert(count==0,'Discard previous character packets')
receive('one',65535,true);r.advance(201);assert(count==1 and colors==1)
visible=false;r.advance(34);assert(removed==1)
visible=true;r.advance(201);assert(count==2 and colors==2,'Restored radar icon retains custom color')
receive('one',65535,false);r.advance(34);assert(removed==2,'Server concealment removes radar blip')
receive('one',65535,true,'ping',100);r.advance(34);assert(count==3);r.advance(100);assert(removed==3,'Local TTL expires without waiting for network')
receive('one',65535,true);r.advance(201);local before=removed
r.emit('volia:player:character:loading',0);assert(removed==before+1,'Character change releases blips immediately')
receive('one',65535,true);r.advance(201);assert(removed==before+1,'Loading rejects even matching-character packets')
r.emit('volia:player:character:spawned',0)
receive('one',65535,true);r.advance(201);before=removed;r.advance(2100);assert(removed==before+1,'Missing snapshots expire instead of leaving ghost markers')
print('PASS: trusted character marker packets, visibility policy, radar color restoration, ping expiry and lifecycle cleanup')
-- Middle click no longer requires aiming or pointing; only normal gameplay input.
r.load('shared/core/cooldowns.lua');r.load('shared/player/actions.lua')
e.Volia.UI.isGameplayInputAvailable=function()return true end
e.IsEntityDead=function()return false end
local vector={};vector.__sub=function(a,b)return setmetatable({x=a.x-b.x,y=a.y-b.y,z=a.z-b.z},vector)end;vector.__len=function(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
local function v(x)return setmetatable({x=x,y=0,z=0},vector)end
e.GetEntityCoords=function()return v(0)end
e.Volia.Aiming={trace=function()return {point=v(20)}end}
local pings=0
e.Volia.UI.requestServer=function(name,data,done)assert(name=='groups-ping' and data.point.x==20);pings=pings+1;done({ok=true})end
r.emit('volia:groups:ping',0);r.advance(1)
assert(pings==1,'Unarmed middle click places a camera-directed ping')
r.emit('volia:groups:ping',0);r.advance(1);assert(pings==1,'Shared client cooldown suppresses redundant requests')
e.Volia.UI.isGameplayInputAvailable=function()return false end;r.advance(1000);r.emit('volia:groups:ping',0);r.advance(1);assert(pings==1,'Menu focus blocks ping')
print('PASS: unconditional gameplay middle-click ping, shared cooldown and focus guard')

local pending,response
e.Volia.UI.requestServer=function(_,_,callback)pending=callback end
r.callbacks['groups-snapshot']({},function(value)response=value end)
id='two';pending({ok=true,state={characterId='one',groups={{id='old'}}}})
assert(response.ok==false and response.state==nil,'Previous character callback must not repopulate NUI')
print('PASS: stale group request response is rejected after character switch')

-- Loading the same character also fences requests, even when the ID/ped is reused.
id='two';response=nil
r.callbacks['groups-snapshot']({},function(value)response=value end)
r.emit('volia:player:character:loading',0);r.emit('volia:player:character:spawned',0)
pending({ok=true,state={characterId='two',groups={}}})
assert(response.ok==false,'Respawn generation rejects old callbacks')
receive('two',65535,true);r.advance(250)
local messages=#r.sent;local colorCount=colors
r.advance(300)
assert(#r.sent==messages,'Static markers do not flood NUI every render tick')
receive('two',65535,true);r.advance(100)
assert(colors==colorCount,'Heartbeat does not repeat native blip color writes')
print('PASS: respawn fencing and stationary marker presentation deduplication')

local projected=0.6
local projections=0
e.GetScreenCoordFromWorldCoord=function()projections=projections+1;return 1,projected,0.5 end
local before=r.now
receive('two',65535,true)
r.advance(2)
assert(projections>0,'Incoming markers render immediately rather than waiting for the idle polling interval')
local firstFrames=projections;projected=0.7;r.advance(16)
assert(projections>firstFrames and r.sent[#r.sent].payload.markers[1].x==0.7,'Camera projection updates each active frame')
r.emit('volia:groups:markers',65535,{characterId='two',markers={}});r.advance(2)
local emptyFrames=projections;r.advance(1000)
assert(projections==emptyFrames,'An empty marker set has no continuous projection work')
print('PASS: immediate marker presentation, active camera frames and no idle projection loop')

local function marker(key,kind,author,ttl)
 return {id=key,kind=kind,publicId=author,remainingMs=ttl,point={x=10,y=0,z=0},color='#112233',hud=true,radar=false}
end
r.emit('volia:groups:markers',65535,{characterId='two',markers={marker('old','ping',3,100),marker('member','member',2)}})
r.advance(60)
r.emit('volia:groups:markers',65535,{characterId='two',pingAuthor=4,markers={marker('new','ping',4,5000)}})
r.advance(45)
local present={};for _,item in ipairs(r.sent[#r.sent].payload.markers)do present[item.id]=true end
assert(not present.old and present.new and present.member,'A partial ping cannot refresh the old ping TTL or remove members')
r.advance(1900)
present={};for _,item in ipairs(r.sent[#r.sent].payload.markers)do present[item.id]=true end
assert(not present.member and present.new,'Partial pings do not refresh unrelated stale member timestamps')
print('PASS: partial ping updates preserve independent TTL, member state and stale cleanup')
