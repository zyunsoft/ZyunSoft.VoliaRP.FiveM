Volia.Diagnostics = Volia.Diagnostics or {}
local Catalogs = {}
Volia.Diagnostics.Catalogs = Catalogs
local collectors, active = {}, nil

---@class CatalogExportContext
---@field checkpoint fun() Yield cooperatively; throw on cancellation or timeout.
---@field defer fun(cleanup: fun()) Release feature-owned resources on every exit path.
---@field report fun(message: string)

--- Features own their native queries and resources; this registry owns export delivery and lifecycle.
---@param id string Stable catalog ID, for example character or vehicle.
---@param collect fun(context: CatalogExportContext): table
---@return fun() unregister
function Catalogs.register(id, collect)
	assert(type(id)=='string' and id~='all' and #id<=48 and id:match('^[a-z][a-z0-9_-]*$'), 'Invalid catalog ID')
	assert(type(collect)=='function', 'A catalog collector is required')
	assert(collectors[id]==nil, 'Catalog already registered: '..id)
	collectors[id]=collect
	return function() if collectors[id]==collect then collectors[id]=nil end end
end

local function cleanup(job)
	local success=true
	for index=#job.cleanups,1,-1 do
		local callback=job.cleanups[index];job.cleanups[index]=nil
		local ok=pcall(callback)
		if not ok then success=false;Volia.Logger.error('[Каталог] Не вдалося звільнити ресурси експорту.') end
	end
	return success
end

RegisterNetEvent('volia:catalog:export',function(token,maxBytes,scope)
	if source~=65535 or active or type(token)~='string' or type(maxBytes)~='number' or type(scope)~='string' then return end
	local job={token=token,started=GetGameTimer(),cleanups={}}
	active=job
	CreateThread(function()
		local ok,value=xpcall(function()
			local lastYield,calls=GetGameTimer(),0
			local context={}
			function context.checkpoint()
				if active~=job then error('Export cancelled',0) end
				if Volia.Clock.elapsed(job.started)>240000 then error('Export timed out',0) end
				calls=calls+1
				if calls>=64 or Volia.Clock.elapsed(lastYield)>=2 then
					Wait(0);lastYield=GetGameTimer();calls=0
					if active~=job then error('Export cancelled',0) end
				end
			end
			function context.defer(callback)
				assert(type(callback)=='function','Cleanup callback is required')
				job.cleanups[#job.cleanups+1]=callback
			end
			function context.report(message)
				Volia.Logger.debug('[Каталог] '..tostring(message))
			end
			local ids={}
			for id in pairs(collectors) do if scope=='all' or scope==id then ids[#ids+1]=id end end
			table.sort(ids)
			if #ids==0 then error('No registered catalogs for scope: '..scope,0) end
			local result={version=1,scope=scope,build=GetGameBuildNumber(),
				enhanced=type(IsGameEnhancedVersion)=='function' and IsGameEnhancedVersion() or false,catalogs={},complete=true}
			for _,id in ipairs(ids) do
				context.checkpoint()
				local collect=collectors[id]
				if not collect then error('Catalog unregistered during export: '..id,0) end
				context.report('Collecting: '..id)
				local data=collect(context)
				assert(type(data)=='table' and type(data.complete)=='boolean','Collector must return data with a completeness flag: '..id)
				result.catalogs[#result.catalogs+1]={id=id,data=data}
				result.complete=result.complete and data.complete
				if not cleanup(job) then error('Catalog cleanup failed: '..id,0) end
				context.report(('Collected: %s, complete=%s'):format(id,tostring(data.complete)))
			end
			context.checkpoint()
			local encoded=json.encode(result)
			if #encoded>maxBytes then error('Export exceeds the file size limit; export individual catalog scopes. Nothing was truncated.',0) end
			return encoded
		end,function(message)return tostring(message)end)
		cleanup(job)
		if active~=job then return end
		active=nil
		if ok then TriggerLatentServerEvent('volia:catalog:export-result',128000,token,value)
		else TriggerServerEvent('volia:catalog:export-failed',token);Volia.Logger.error('[Каталог] '..value) end
	end)
end)

RegisterNetEvent('volia:catalog:export-saved',function(message)
	if source==65535 then
		Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message=tostring(message)}})
	end
end)

AddEventHandler('onResourceStop',function(resource)
	if resource~=GetCurrentResourceName() or not active then return end
	local job=active;active=nil;cleanup(job)
end)
