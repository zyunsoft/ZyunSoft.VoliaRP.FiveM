local Runtime = dofile('tests/lua/runtime.lua')

local function setup()
	local r = Runtime.new()
	local e = r.env
	local state = {driver=true, pressed=false, bankReady=false, requests=0, sounds=0, releases=0, engine=false, stopped=0, soundReleased=0}
	local previous = false
	e.Volia.UI = {
		isScreenActive=function() return true end,
		isGameplayControlConsumed=function() return false end,
	isGameplayInputAvailable=function() return true end,
		send=function() end,
		requestServer=function(name, _, callback)
			assert(name=='vehicle-engine-request')
			callback({ok=true, allowed=false})
		end,
	}
	e.Volia.Cooldowns={tryAction=function() return true end}
	e.PlayerPedId=function() return 1 end
	e.GetVehiclePedIsIn=function() return state.driver and 10 or 0 end
	e.GetPedInVehicleSeat=function() return state.driver and 1 or 0 end
	e.DoesEntityExist=function() return true end
	e.GetIsVehicleEngineRunning=function() return state.engine end
	e.GetVehiclePedIsTryingToEnter=function() return 0 end
	e.NetworkHasControlOfEntity=function() return true end
	e.NetworkRequestControlOfEntity=function() end
	e.NetworkGetNetworkIdFromEntity=function() return 99 end
	e.SetVehicleEngineOn=function(_, value) state.engine=value end
	e.SetVehicleKeepEngineOnWhenAbandoned=function() end
	e.DisableControlAction=function() end
	e.IsControlPressed=function(_, control) return control==51 and state.pressed end
	e.IsControlJustPressed=function(_, control)
		if control~=51 then return false end
		local result=state.pressed and not previous; previous=state.pressed; return result
	end
	e.IsDisabledControlPressed=function() return false end
	e.IsDisabledControlJustPressed=function() return false end
	e.RequestScriptAudioBank=function(name, network)
		assert(name=='BARRY3C_IGNITION_FAIL' and network==false)
		state.requests=state.requests+1
		return state.bankReady
	end
	e.ReleaseNamedScriptAudioBank=function(name)
		assert(name=='BARRY3C_IGNITION_FAIL'); state.releases=state.releases+1
	end
	e.GetSoundId=function() return 7 end
	e.StopSound=function(id) assert(id==7); state.stopped=state.stopped+1 end
	e.ReleaseSoundId=function(id) assert(id==7); state.soundReleased=state.soundReleased+1 end
	e.PlaySoundFromEntity=function(id, name, entity, set, network)
		assert(id==7 and state.bankReady and name=='IGNITION_FAIL' and entity==10 and set=='BARRY_03_SOUNDSET' and not network)
		state.sounds=state.sounds+1
	end
	r.load('shared/player/vehicle.lua')
	dofile('tests/lua/vehicle-state-fixture.lua')(r,'client');r.load('client/features/vehicle/engine.lua')
	return r, state
end

local r, state = setup()
r.advance(10)
state.pressed=true; r.advance(10)
assert(state.sounds==0 and not state.engine, 'Відмова не запускає двигун і не відтворює незавантажений звук')
state.bankReady=true; r.advance(100)
assert(state.sounds==1 and not state.engine, 'Звук невдалої спроби відтворюється після завантаження банку')
r.emit('onClientResourceStop', nil, 'another-resource')
assert(state.releases==0)
r.emit('onClientResourceStop', nil, 'volia')
assert(state.releases==1 and state.stopped==1 and state.soundReleased==1, 'Звук і банк звільняються під час зупинки ресурсу')
r.advance(1600)
assert(state.stopped==1 and state.soundReleased==1, 'Зупинка ресурсу не звільняє звук повторно')

local r2, stale = setup()
r2.advance(10); stale.pressed=true; r2.advance(10)
stale.driver=false; r2.advance(100); stale.bankReady=true; r2.advance(100)
assert(stale.sounds==0, 'Звук не відтворюється після виходу водія з автомобіля')

local r3, missing = setup()
r3.advance(10); missing.pressed=true; r3.advance(1600)
assert(missing.sounds==0 and missing.requests<=32 and #r3.logs==1, 'Невдале завантаження обмежене за часом і записується один раз')
local r4, finished = setup()
finished.bankReady=true; r4.advance(10); finished.pressed=true; r4.advance(1600)
assert(finished.sounds==1 and finished.stopped==1 and finished.soundReleased==1, 'Звуковий канал звільняється після спроби')
print('Успішно: завантаження аудіобанку, невдала спроба та життєвий цикл звуку')
