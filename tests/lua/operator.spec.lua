local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local notices={}
e.Volia.Player.Chat={notice=function(player,message)notices[#notices+1]={player,message}end}
r.load('shared/core/cooldowns.lua')
r.load('server/features/admin/operator.lua')
local operator=e.Volia.Admin.Operator
local calls=0
operator.register('fixture',function(player)calls=calls+1;operator.notice(player,'private')end)
assert(not pcall(operator.register,'fixture',function()end),'Duplicate registrations are rejected')
local function run(player,action)
 local result
 r.call(e.Volia.UI.Requests.handlers['operator-action'],player,{action=action},function(value)result=value end)
 return result
end
assert(not run(1,'fixture').ok and calls==0,'An ordinary player cannot invoke an operator action')
r.emit('txAdmin:events:adminAuth',0,{netid=1,isAdmin=true})
assert(operator.allowed(1) and run(1,'fixture').ok and calls==1)
assert(not run(1,'fixture').ok and calls==1,'The common cooldown prevents rapid repeated actions')
assert(notices[1][1]==1,'Operator feedback is personal')
r.emit('txAdmin:events:adminAuth',0,{netid=1,isAdmin=false});r.advance(1001)
assert(not run(1,'fixture').ok and calls==1,'Revocation applies to already open menus')
r.emit('txAdmin:events:adminAuth',0,{netid=1,isAdmin=true})
r.emit('txAdmin:events:adminAuth',0,{netid=-1,isAdmin=false})
assert(not operator.allowed(1),'A txAdmin forced reauthentication revokes every cached grant')
r.emit('txAdmin:events:adminAuth',0,{netid=2,isAdmin=true})
r.emit('playerDropped',2)
assert(not operator.allowed(2),'Source reuse never inherits operator permissions')
r.emit('onResourceStart',0,'volia')
assert(r.sent[#r.sent].event=='txcl:reAuth','Resource restart uses the standard txAdmin reauthentication lifecycle')
local remove=operator.register('temporary',function()end);remove();assert(not operator.actions.temporary)
print('PASS: txAdmin authority, action registry, duplicate IDs, cooldown, revocation, restart, source reuse and private notices')
