local Runtime = dofile('tests/lua/runtime.lua')
local r, pressed, held = Runtime.new(), false, false
local e = r.env
local inputControl=51
local consumedControl
local owner, results, cancel, alive = nil, {}, false, true
e.Volia.UI = {
	Contracts={keyBindings={{event='volia:context-menu:target:toggle',control=51}}},
	consumePausePress=function() end,
	consumeGameplayControl=function(control, minimum) assert(control==inputControl and minimum==500);consumedControl=control end,
	blockGameplayControlsWithCamera=function() e.DisableAllControlActions(0) end,
	acquireGameplayInput=function(token,action)
		if owner or (e.Volia.Player.Actions and not e.Volia.Player.Actions.allows(action or 'gameplay')) then return nil end
		owner=token
		return function() if owner==token then owner=nil end end
	end,
	isGameplayInputAvailable=function(token,action) return alive and (owner==nil or owner==token) and (not e.Volia.Player.Actions or e.Volia.Player.Actions.allows(action or 'gameplay')) end,
	send=function(message) r.sent[#r.sent+1]=message end,
	callback=function(name,fn) r.callbacks[name]=fn end,
}
local vehicle=0
e.GetVehiclePedIsIn=function()return vehicle end
e.PlayerPedId=function() return 1 end
e.DoesEntityExist=function() return true end
e.IsEntityDead=function() return false end
e.GetControlInstructionalButton=function() return 't_K' end
e.DisableAllControlActions=function() end
e.IsDisabledControlPressed=function(_,control) return control==inputControl and held end
e.IsDisabledControlJustPressed=function(_,control)
	if control==inputControl then local value=pressed;pressed=false;return value end
	if control==200 then local value=cancel;cancel=false;return value end
	return false
end
r.load('client/core/ui/control-labels.lua')
r.load('client/core/minigames/service.lua')
r.load('client/features/minigames/button-mash.lua')
local function start(options)
	return e.Volia.Minigames.start('button-mash', options or {increment=30,decay=10,timeout=10}, function(result,id)
		results[#results+1]={result=result,id=id}
	end)
end
local id=start();assert(id and owner)
assert(not start(), 'An active minigame owns input exclusively')
local state
r.callbacks['minigame-state']({},function(value) state=value.minigame end)
assert(state.visible and state.id==id and state.key=='K')
-- A key held before the session starts cannot count as a new press.
pressed=true;held=true;r.advance(1);assert(e.Volia.Minigames.getState().progress==0)
pressed=false;held=false;r.advance(2)
pressed=true;held=true;r.advance(1);local progress=e.Volia.Minigames.getState().progress
assert(progress>29.9 and progress<=30,'One press increments once')
r.advance(1000);assert(e.Volia.Minigames.getState().progress<progress,'Progress decays by elapsed time while held')
for _=1,3 do held=false;r.advance(1);pressed=true;held=true;r.advance(1) end
assert(results[1].result=='success' and results[1].id==id and not owner,'Success releases owned input')
id=start();r.advance(1);cancel=true;r.advance(1)
assert(results[2].result=='cancelled' and not owner,'Escape cancels and releases input')
id=start({increment=20,decay=1,timeout=0.01});r.advance(20)
assert(results[3].result=='failure' and not owner,'A timeout fails once')
assert(not start({increment=0,decay=1}), 'Invalid configuration is rejected')
local disposed=e.Volia.Minigames.register('custom',{create=function() return {progress=0,update=function() return 'success' end} end})
id=e.Volia.Minigames.start('custom',{},function(result) results[#results+1]={result=result} end);r.advance(1)
assert(id and results[4].result=='success');disposed()
assert(not e.Volia.Minigames.start('custom',{},function() end),'A separate type can be unregistered')
id=start();alive=false;r.advance(2)
assert(results[5].result=='cancelled' and not owner,'Screen or input loss cancels the active session')
alive=true;id=start();e.DisableAllControlActions=function() error('native failure') end;r.advance(1)
assert(results[6].result=='failure' and not owner, 'Unexpected input errors release the session and its controls')
e.DisableAllControlActions=function()end
local completionCount=0
local definition={create=function()return {progress=0,update=function()end}end}
local remove=e.Volia.Minigames.register('owned',definition)
assert(e.Volia.Minigames.start('owned',{},function(result)assert(result=='cancelled');completionCount=completionCount+1 end))
remove();assert(not owner and completionCount==1 and not e.Volia.Minigames.isActive(),'Unregistering a running type cancels its whole input session')
local removeNext=e.Volia.Minigames.register('owned',definition)
remove();assert(e.Volia.Minigames.start('owned',{},function()end),'A repeated disposer cannot delete a replacement type')
removeNext()
for _,value in ipairs({'bad',-1,math.huge,0/0})do
 assert(not start({minimumDurationMs=value}),'Invalid common duration cannot acquire input')
end
e.GetControlInstructionalButton=function()return 'b_2000'end
assert(start()and e.Volia.Minigames.getState().key=='Space','Minigames resolve special key labels through the shared input API')
e.Volia.Minigames.cancel()
inputControl=24;held=true;pressed=true
e.GetControlInstructionalButton=function()return ''end
vehicle=10
local mouse=start({increment=100,decay=0,timeout=10})
r.advance(1)
assert(mouse and e.Volia.Minigames.getState().key=='ЛКМ' and e.Volia.Minigames.getState().progress==0,
 'Mouse hint is shown and the click that opened the action is ignored')
held=false;pressed=false;r.advance(1)
held=true;pressed=true;r.advance(1)
assert(not owner and consumedControl==24 and results[#results].result=='success',
 'The final mouse click is consumed before gameplay input is released')
vehicle=0
inputControl=38
e.Volia.UI.Contracts.keyBindings[1].control=38
assert(start({increment=100,decay=0,timeout=10}))
held=false;pressed=false;r.advance(1)
held=true;pressed=true;r.advance(1)
assert(consumedControl==38 and not owner,'On foot the shared control uses the current context binding')
inputControl=51
e.Volia.UI.Contracts.keyBindings[1].control=51
e.Volia.UI.consumeGameplayControl=function()error('native cleanup failed')end
local completed=false
assert(e.Volia.Minigames.start('button-mash',{increment=20,decay=10,timeout=10},function(result)assert(result=='cancelled');completed=true end))
e.Volia.Minigames.cancel()
assert(completed and not owner and not e.Volia.Minigames.isActive(),'A failed native cleanup cannot retain input or skip the owning domain completion')
print('PASS: minigame registration, ownership, input, decay, success, cancellation, timeout and cleanup')

r.load('client/core/minigames/timed-action.lua')
local outcome
e.Volia.UI.consumeGameplayControl=function()error('A timed action must not consume an unrelated gameplay button')end
e.IsDisabledControlPressed=function()error('A timed action must not poll a gameplay button')end
e.IsDisabledControlJustPressed=function(_,control)
 assert(control==200 or control==322,'Only cancellation is read by a timed action')
 if control==200 and cancel then cancel=false;return true end
 return false
end
local function timed(duration)
 outcome=nil
 return e.Volia.Minigames.start('timed-action',{title='Action',durationMs=duration},function(result)outcome=result end)
end
for _,duration in ipairs({3000,4000,6000})do
 assert(timed(duration) and owner)
 r.advance(duration/2)
 local progress=e.Volia.Minigames.getState()
 assert(progress.type=='timed-action' and progress.key==nil and math.abs(progress.progress-50)<0.1 and not outcome)
 r.advance(duration/2-1);assert(not outcome,'Cannot complete before the configured duration')
 r.advance(2);assert(outcome=='success' and not owner and not e.Volia.Minigames.isActive())
end
assert(timed(3000));r.advance(1000);cancel=true;r.advance(1)
assert(outcome=='cancelled' and not owner and not e.Volia.Minigames.getState().visible,'Escape cancels and releases progress and controls')
r.advance(4000);assert(outcome=='cancelled','An elapsed cancelled timer cannot later succeed')
assert(timed(3000));alive=false;r.advance(1)
assert(outcome=='cancelled' and not owner,'Losing gameplay access cancels a timed action')
alive=true
for _,duration in ipairs({0,-1,math.huge,0/0,120001,'3000'})do
 assert(not timed(duration) and not owner,'Invalid durations cannot acquire input')
end
r.load('shared/player/actions.lua')
local releasePolicy=e.Volia.Player.Actions.register('repair-test',function(action)return action=='vehicle:repair' end)
assert(not timed(3000),'Actor policy blocks an unrelated timed action')
assert(e.Volia.Minigames.start('timed-action',{durationMs=4000,inputAction='vehicle:repair'},function(result)outcome=result end))
r.advance(1000);assert(owner and e.Volia.Minigames.isActive(),'An authorized timed action keeps its domain permission during progress')
r.advance(3001);assert(outcome=='success' and not owner)
releasePolicy()
assert(timed(3000));r.emit('onClientResourceStop',0,'volia');r.advance(4000)
assert(outcome=='cancelled' and not owner,'Stopping the resource cannot leave a running timed action')
print('PASS: automatic progress, exact durations, no action-button input, Escape, access loss and resource-stop cancellation')
