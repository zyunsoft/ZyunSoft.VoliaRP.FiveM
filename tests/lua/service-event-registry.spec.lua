local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
r.load('server/core/service/init.lua')
r.load('server/core/service/errors.lua')
r.load('server/core/service/events/registry.lua')
local events=r.env.Volia.ServiceClient.Server.Events
local calls=0
local handler=function(_,done)calls=calls+1;done(nil);done('late')end
local remove=events.register('feature.changed',handler)
remove()
local replacement=events.register('feature.changed',handler)
remove()
local replies=0
events.dispatch({type='feature.changed'},function(error)assert(error==nil);replies=replies+1 end)
assert(calls==1 and replies==1,'A stale disposer cannot remove a new registration of the same callback; completion is once')
replacement()
events.dispatch({type='feature.changed'},function(error)assert(error and error.code=='unknown_event')end)
events.register('throws',function()error('domain failure')end)
events.dispatch({type='throws'},function(error)assert(error and error.code=='event_handler_error')end)
print('PASS: service event registration identity, stale cleanup, exactly-once completion and domain exception isolation')
