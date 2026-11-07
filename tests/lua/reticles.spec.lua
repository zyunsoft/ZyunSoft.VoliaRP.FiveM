local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
e.Volia.UI = { send = function(message) r.sent[#r.sent + 1] = message end }
e.PlayerPedId = function() return 1 end
e.Volia.Targeting = { getTarget = function() return nil end }
r.load('client/core/reticles/registry.lua')
r.load('client/features/reticles/interaction.lua')
r.load('client/features/reticles/controller.lua')
local api = e.Volia.Reticles
local context = { available = true, aiming = false, inVehicle = false,
	target = { entity = 9, label = 'Транспорт', distance = 2 } }
api.update(context)
assert(api.getState().id == 'interaction' and api.getState().visible)
local count = #r.sent
api.update(context)
assert(#r.sent == count, 'Unchanged presentation is not resent')
context.aiming = true
api.update(context)
assert(not api.getState().visible, 'Interaction reticle yields to weapon aiming')
assert(context.target.entity == 9, 'Hiding reticle does not alter targeting state')
context.aiming = false
context.target.distance = 4
api.update(context)
assert(not api.getState().visible, 'Detection and interaction ranges are independent')
context.target.distance = 2
api.update(context)
local unregister = api.register({ id = 'future-reticle', priority = 50, resolve = function() return { label = 'Інший приціл' } end })
api.update(context)
assert(api.getState().id == 'future-reticle', 'New reticle does not require changing targeting')
unregister()
api.update(context)
assert(api.getState().id == 'interaction')
context.available = false
api.update(context)
assert(not api.getState().visible)
context.available = true
api.update(context)
local response
r.callbacks['reticle-state']({}, function(value) response = value end)
assert(response.ok and response.reticle.id == 'interaction', 'Late HUD mount obtains current state')
local state = api.getState()
state.id = 'tampered'
assert(api.getState().id == 'interaction')
io.write('PASS: independent reticle selection, priority, distance, aiming, visibility and initial snapshot\n')

local aiming,pointing=false,true
e.Volia.Player.Pointing={isActive=function()return pointing end}
e.Volia.Aiming={isAiming=function()return aiming end,livingTarget=function()error('Pointing must not run weapon hit detection')end}
r.load('client/features/reticles/aiming.lua')
context.available=true;context.aiming=false;api.update(context)
assert(api.getState().id=='aiming' and api.getState().danger==false,'An active pointing gesture displays a white center dot')
pointing=false;api.update(context)
assert(api.getState().id~='aiming','Stopping the gesture releases the center dot')
print('PASS: pointing center dot, weapon-independent visibility and reticle priority')
