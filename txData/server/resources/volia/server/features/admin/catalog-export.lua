-- Administrative, explicitly requested asset inspection. No gameplay persistence.
local active
local sequence=0
local maxBytes=16*1024*1024
local function notice(player,message)
	if player>0 then Volia.Admin.Operator.notice(player,message)
	else Volia.Logger.info('[Каталог] '..message) end
end
local function finish(message)
	local job=active;active=nil
	if job then
		notice(job.requester,message)
		if job.player~=job.requester and GetPlayerName(job.player) then
			TriggerClientEvent('volia:catalog:export-saved',job.player,message)
		end
	end
end
local function startExport(player,args)
	if player~=0 and not Volia.Admin.Operator.allowed(player) then
		if Volia.Cooldowns.try('catalog:permission-feedback',1000,player) then
			TriggerClientEvent('volia:catalog:export-saved',player,'Недостатньо прав для експорту каталогів. Зверніться до адміністратора.')
		end
		return
	end
	local target=tonumber(args[1]) or (player>0 and player or nil)
	if not target or target%1~=0 or target<=0 or not GetPlayerName(target) then notice(player,'Вкажіть ID гравця у грі.');return end
	if active then notice(player,'Вивантаження вже триває.');return end
	local scope=args[2] or 'all'
	if #scope>48 or not scope:match('^[a-z][a-z0-9_-]*$') then notice(player,'Неприпустимий каталог.');return end
	sequence=sequence+1
	local token=('%s-%s-%s'):format(os.time(),GetGameTimer(),sequence)
	local job={player=target,requester=player,token=token,scope=scope}
	active=job
	TriggerClientEvent('volia:catalog:export',target,token,maxBytes,scope)
	notice(player,'Розпочато вивантаження каталогів гри: '..scope..'.')
	SetTimeout(300000,function()if active==job then finish('Час вивантаження вичерпано.') end end)
end
Volia.Admin.Operator.register('catalog-export',function(player) startExport(player,{player,'all'}) end)

local function matches(player,token)
	return active and active.player==player and active.token==token
end
RegisterNetEvent('volia:catalog:export-failed',function(token)
	local player=tonumber(source)
	if matches(player,token) then finish('Не вдалося вивантажити каталог. Подробиці у F8 гравця.') end
end)
RegisterNetEvent('volia:catalog:export-result',function(token,encoded)
	local player=tonumber(source)
	if not matches(player,token) then return end
	if type(encoded)~='string' or #encoded>maxBytes then finish('Неприпустимий розмір каталогу.');return end
	local ok,data=pcall(json.decode,encoded)
	if not ok or type(data)~='table' or data.version~=1 or data.scope~=active.scope or type(data.catalogs)~='table' or type(data.complete)~='boolean'
		or #data.catalogs<1 or #data.catalogs>32 then
		finish('Неприпустимий формат каталогу.');return
	end
	local ids,complete={},true
	for _,catalog in ipairs(data.catalogs) do
		if type(catalog)~='table' or type(catalog.id)~='string' or #catalog.id>48 or not catalog.id:match('^[a-z][a-z0-9_-]*$') or ids[catalog.id]
			or type(catalog.data)~='table' or type(catalog.data.complete)~='boolean'
			or (active.scope~='all' and (catalog.id~=active.scope or #data.catalogs~=1)) then
			finish('Неприпустимий формат каталогу.');return
		end
		ids[catalog.id]=true;complete=complete and catalog.data.complete
	end
	if complete~=data.complete then finish('Невідповідність статусу повноти каталогів.');return end
	local filename='game-catalog-'..active.token..'.json'
	local saved=SaveResourceFile(GetCurrentResourceName(),filename,encoded,#encoded)
	if not saved then finish('Не вдалося записати файл каталогу.');return end
	finish(('Збережено %s (%s байтів; повний=%s).'):format(filename,#encoded,tostring(data.complete==true)))
end)
AddEventHandler('playerDropped',function()
	if active and active.player==tonumber(source) then finish('Вивантаження перервано: гравець відключився.') end
end)
