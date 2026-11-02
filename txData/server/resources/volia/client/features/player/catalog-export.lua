local Catalog=Volia.Player.AppearanceInspection
local function cleanup(job)
	if job.ped and DoesEntityExist(job.ped) then DeleteEntity(job.ped) end
	job.ped=nil
	if job.model then SetModelAsNoLongerNeeded(job.model);job.model=nil end
end

Volia.Diagnostics.Catalogs.register('character',function(context)
	local job={}
	context.defer(function()cleanup(job)end)
	local function checkpoint()
		context.checkpoint()
		if job.ped and not DoesEntityExist(job.ped) then error('Catalog ped was removed',0) end
	end
	-- Snapshot diagnostics are separate from completeness of the available option catalogs.
	local result={models={},localAppearance=Catalog.snapshot(PlayerPedId()),complete=true}
	for index,name in ipairs({'mp_m_freemode_01','mp_f_freemode_01'}) do
		checkpoint()
		job.model=GetHashKey(name)
		RequestModel(job.model)
		local started=GetGameTimer()
		while not HasModelLoaded(job.model) do
			if Volia.Clock.elapsed(started)>10000 then error('Model load timed out: '..name,0) end
			Wait(0);checkpoint()
		end
		local position=GetEntityCoords(PlayerPedId())
		job.ped=CreatePed(4,job.model,position.x,position.y,position.z-100.0,0.0,false,false)
		if not job.ped or job.ped==0 or not DoesEntityExist(job.ped) then error('Could not create catalog ped',0) end
		SetEntityVisible(job.ped,false,false)
		SetEntityCollision(job.ped,false,false)
		FreezeEntityPosition(job.ped,true)
		SetBlockingOfNonTemporaryEvents(job.ped,true)
		local model=Catalog.collect(job.ped,index+2,checkpoint)
		model.name=name;result.models[#result.models+1]=model
		result.complete=result.complete and model.complete
		cleanup(job)
		context.report(('Character model: %s, complete=%s'):format(name,tostring(model.complete)))
	end
	return result
end)
