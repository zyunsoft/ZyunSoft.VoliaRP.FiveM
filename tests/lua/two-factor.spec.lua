local Runtime = dofile('tests/lua/runtime.lua')
local kvp, encoded, nextJson = {}, {}, 0
local time = 1700000100
local function make()
 local r = Runtime.new()
 local e = r.env
 local handlers = {}
 local connections = {}
 local screen = 'game'
 local available = true
 e.os = setmetatable({time=function() return time end}, {__index=os})
 e.json = {null={}, encode=function(v) nextJson=nextJson+1; encoded[tostring(nextJson)]=v; return tostring(nextJson) end, decode=function(s) return encoded[s] end}
 e.GetResourceKvpString=function(k) return kvp[k] end
 e.GetResourceKvpInt=function(k) return kvp[k] or 0 end
 e.SetResourceKvp=function(k,v) kvp[k]=v end
 e.SetResourceKvpInt=e.SetResourceKvp
 e.DeleteResourceKvp=function(k) kvp[k]=nil end
 e.exports={volia={
  twoFactorAvailable=function() return available end,
  twoFactorPrepare=function() return {record={id=string.rep('a',32),secret={sealed=true}},uri='otpauth://totp/test?secret=SECRET'} end,
  twoFactorNonce=function() return string.rep('d',32) end,
  twoFactorCheck=function(_,_,_,code,now) if code=='123456' then return math.floor(now/30) end end,
 }}
 e.Volia.Player.Settings={writeTwoFactor=function(_, userId, value, _, done)
  for _, connection in pairs(connections) do if connection.userId==userId then connection.settings.twoFactor=value end end
  done(true)
 end}
 e.Volia.ServiceClient={Server={PlayerConnection={get=function(s) return connections[s] end}}}
 e.Volia.UI={Requests={register=function(name, fn) handlers[name]=fn end}, Screens={get=function() return {id=screen} end}}
 r.load('server/features/player/two-factor.lua')
 local function call(name, id, data) local result; handlers['two-factor-'..name](id,data or {},function(v) result=v end); return result end
 return {r=r,e=e,connections=connections,call=call,screen=function(s) screen=s end,available=function(v) available=v end}
end
local t=make()
t.connections[1]={userId='user-a',settings={}}
assert(t.e.Volia.Player.TwoFactor.isAllowed(1))
local initial=t.call('status',1); assert(initial.ok and not initial.enabled and initial.available)
local setup=t.call('enroll',1); assert(setup.ok and setup.uri and not t.connections[1].settings.twoFactor)
assert(not t.call('confirm',1,{code='000000'}).ok)
assert(t.call('confirm',1,{code='123456'}).ok)
assert(t.connections[1].settings.twoFactor.secret.sealed)
local status=t.call('status',1); assert(status.enabled and status.verified and status.secret==nil and status.uri==nil)
t.r.emit('playerDropped',1)
t.screen('character-selection')
assert(not t.e.Volia.Player.TwoFactor.isAllowed(1))
assert(not t.call('verify',1,{code='123456'}).ok) -- reused setup code
time=time+30
assert(t.call('verify',1,{code='123456'}).ok)
assert(t.e.Volia.Player.TwoFactor.isAllowed(1))
t.available(false); assert(not t.e.Volia.Player.TwoFactor.isAllowed(1)); t.available(true)
t.screen('game'); assert(not t.call('disable',1,{code='123456'}).ok)
time=time+30; assert(t.call('disable',1,{code='123456'}).ok)
assert(t.e.Volia.Player.TwoFactor.isAllowed(1) and not t.call('status',1).enabled)
local u=make(); u.connections[2]={userId='user-b',settings={twoFactor={id=string.rep('b',32),secret={}}}}; u.screen('character-selection')
for i=1,5 do assert(not u.call('verify',2,{code='wrong'}).ok) end
local restarted=make(); restarted.connections[2]=u.connections[2]; restarted.screen('character-selection')
assert(not restarted.call('verify',2,{code='123456'}).ok)
time=time+61; assert(restarted.call('verify',2,{code='123456'}).ok)
restarted.r.emit('playerDropped',2); assert(not restarted.call('verify',2,{code='123456'}).ok)
print('PASS: TOTP enrollment, session gate, replay, lockout, restart and disable')

local race=make(); race.connections[4]={userId='user-race',settings={}}
local completion
race.e.Volia.Player.Settings.writeTwoFactor=function(_,_,_,_,done) completion=done end
assert(race.call('enroll',4).ok)
race.call('confirm',4,{code='123456'})
race.connections[5]={userId='user-race',settings={}}
assert(not race.e.Volia.Player.TwoFactor.isAllowed(5))
completion(true)
assert(not race.e.Volia.Player.TwoFactor.isAllowed(5), 'A stale newly bound connection must use the committed account security state')
local transient=make(); transient.connections[6]={userId='user-uncertain',settings={}}
local attempts=0
transient.e.Volia.Player.Settings.writeTwoFactor=function(_,_,_,_,done) attempts=attempts+1; done(false) end
assert(transient.call('enroll',6).ok); transient.call('confirm',6,{code='123456'})
assert(not transient.e.Volia.Player.TwoFactor.isAllowed(6) and attempts==1)
assert(transient.call('status',6).pending == true and attempts==1, 'Pending status does not cause unbounded retries')
transient.r.advance(5000); assert(attempts==2, 'An uncertain write is retried on a bounded schedule')
local recover=make(); recover.connections[7]={userId='user-uncertain',settings={}}
local recoveredWrite
recover.e.Volia.Player.Settings.writeTwoFactor=function(_,_,value,_,done) recoveredWrite={value=value,done=done} end
assert(not recover.e.Volia.Player.TwoFactor.isAllowed(7) and recoveredWrite and recoveredWrite.value)
recoveredWrite.done(true)
assert(not recover.e.Volia.Player.TwoFactor.isAllowed(7), 'Recovering an uncertain enrollment requires authentication')
local broken=make(); broken.connections[8]={userId='user-broken',settings={twoFactor={id=string.rep('c',32),secret={}}}}; broken.screen('character-selection')
broken.e.exports.volia.twoFactorCheck=function() return -1 end
for i=1,6 do assert(broken.call('verify',8,{code='123456'}).error:find('недоступна')) end
print('PASS: stale connections, durable uncertain writes and credential errors')
