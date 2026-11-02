local allowed, revision = false, 0
local confirmation
Volia.ContextMenus.registerContextProvider('operator',function() return {allowed=allowed} end)
Volia.UI.serverCallback('operator-action')
Volia.UI.serverCallback('operator-state')
RegisterNetEvent('volia:operator:access',function(value)
	if source~=65535 then return end
	revision=revision+1
	allowed=value==true
	if not allowed then
		Volia.ContextMenus.close()
		if confirmation and confirmation.gameId then Volia.Minigames.cancel(confirmation.gameId) end
	end
end)
AddEventHandler('volia:ui:ready',function()
	local requested=revision
	Volia.UI.requestServer('operator-state',{},function(result)
		if requested==revision then allowed=result.ok==true and result.allowed==true end
	end)
end)

Volia.UI.callback('operator-recreate-confirm',function(_,done,metadata)
	if not allowed or confirmation or not Volia.UI.isScreenActive('game') then
		return done({ok=false,error='Дія оператора недоступна.'})
	end
	if not Volia.Cooldowns.tryAction('operator:recreate',1000) then return done({ok=true,cooldown=true}) end
	local id=Volia.Player.CharacterSession.getId()
	if type(id)~='string' then return done({ok=false,error='Персонажа не вибрано.'}) end
	local session={ped=PlayerPedId()}
	confirmation=session
	Volia.ContextMenus.close()
	CreateThread(function()
		local started=GetGameTimer()
		while confirmation==session and allowed and not Volia.UI.isGameplayInputAvailable() and Volia.Clock.elapsed(started)<3000 do Wait(0) end
		if confirmation~=session then return end
		if not allowed or not Volia.UI.isGameplayInputAvailable() then
			confirmation=nil;return done({ok=false,cancelled=true})
		end
		session.gameId=Volia.Minigames.start('button-mash',{
			control=51,title='Повернутися до створення персонажа',description='Натискайте для підтвердження',
			minimum=0,maximum=100,initial=0,increment=8,decay=10,timeout=30,minimumDurationMs=1500,
		},function(result)
			if confirmation~=session then return end
			confirmation=nil
			if result~='success' or not allowed or not Volia.UI.isScreenActive('game') or PlayerPedId()~=session.ped
				or Volia.Player.CharacterSession.getId()~=id then
				return done({ok=false,cancelled=true})
			end
			Volia.UI.requestServer('operator-action',{action='recreate-character',characterId=id},done,metadata)
		end)
		if not session.gameId then confirmation=nil;done({ok=false,error='Інша взаємодія ще триває.'}) end
	end)
end)
