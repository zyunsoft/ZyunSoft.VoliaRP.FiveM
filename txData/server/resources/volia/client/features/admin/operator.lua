local allowed, revision = false, 0
Volia.ContextMenus.registerContextProvider('operator',function() return {allowed=allowed} end)
Volia.UI.serverCallback('operator-action')
Volia.UI.serverCallback('operator-state')
RegisterNetEvent('volia:operator:access',function(value)
	if source~=65535 then return end
	revision=revision+1
	allowed=value==true
	if not allowed then
		Volia.ContextMenus.close()
	end
end)
AddEventHandler('volia:ui:ready',function()
	local requested=revision
	Volia.UI.requestServer('operator-state',{},function(result)
		if requested==revision then allowed=result.ok==true and result.allowed==true end
	end)
end)

Volia.UI.callback('operator-recreate-confirm',function(_,done,metadata)
	if not allowed or not Volia.UI.isScreenActive('game') then
		return done({ok=false,error='Дія оператора недоступна.'})
	end
	if not Volia.Cooldowns.tryAction('operator:recreate',1000) then return done({ok=true,cooldown=true}) end
	local id=Volia.Player.CharacterSession.getId()
	if type(id)~='string' then return done({ok=false,error='Персонажа не вибрано.'}) end
	Volia.ContextMenus.close()
	Volia.UI.requestServer('operator-action',{action='recreate-character',characterId=id},done,metadata)
end)
