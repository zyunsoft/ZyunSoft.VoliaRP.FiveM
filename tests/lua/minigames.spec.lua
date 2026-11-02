local Runtime = dofile('tests/lua/runtime.lua')
local r, pressed, held = Runtime.new(), false, false
local e = r.env
local owner, results, cancel, alive = nil, {}, false, true
e.Volia.UI = {
	consumePausePress=function() end,
	consumeGameplayControl=function(control, minimum) assert(control==51 and minimum==500) end,
	blockGameplayControlsWithCamera=function() e.DisableAllControlActions(0) end,
	acquireGameplayInput=function(token)
		if owner then return nil end
		owner=token
		return function() if owner==token then owner=nil end end
	end,
	isGameplayInputAvailable=function(token) return alive and (owner==nil or owner==token) end,
	send=function(message) r.sent[#r.sent+1]=message end,
	callback=function(name,fn) r.callbacks[name]=fn end,
}
e.PlayerPedId=function() return 1 end
e.DoesEntityExist=function() return true end
e.IsEntityDead=function() return false end
e.GetControlInstructionalButton=function() return 't_K' end
e.DisableAllControlActions=function() end
e.IsDisabledControlPressed=function(_,control) return control==51 and held end
e.IsDisabledControlJustPressed=function(_,control)
	if control==51 then local value=pressed;pressed=false;return value end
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
e.Volia.UI.consumeGameplayControl=function()error('native cleanup failed')end
local completed=false
assert(e.Volia.Minigames.start('button-mash',{increment=20,decay=10,timeout=10},function(result)assert(result=='cancelled');completed=true end))
e.Volia.Minigames.cancel()
assert(completed and not owner and not e.Volia.Minigames.isActive(),'A failed native cleanup cannot retain input or skip the owning domain completion')
print('PASS: minigame registration, ownership, input, decay, success, cancellation, timeout and cleanup')
