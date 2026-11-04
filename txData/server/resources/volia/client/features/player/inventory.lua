local previewId, overlayOpen
Volia.UI.callback('inventory-state', function(data, done, metadata)
	local id = Volia.Player.CharacterSession.getId()
	if not id or not Volia.UI.isScreenActive('game') then
		return done({ ok = false, cancelled = true })
	end
	Volia.UI.requestServer('inventory-state', data, function(result)
		if Volia.Player.CharacterSession.getId() ~= id or not Volia.UI.isScreenActive('game') then
			return done({ ok = false, cancelled = true })
		end
		if result.ok and (type(result.state) ~= 'table' or result.state.characterId ~= id) then
			return done({ ok = false, error = 'Стан персонажа змінився. Відкрийте інвентар повторно.' })
		end
		done(result)
	end, metadata)
end)
Volia.UI.registerOverlayGuard('inventory', function()
	return Volia.UI.isScreenActive('game')
		and Volia.Player.CharacterSession.getId() ~= nil
		and Volia.Player.Actions.allows('overlay:inventory')
		and (not previewId or Volia.Presentation.Portrait.isActive('inventory'))
end)

local function stopPreview()
	Volia.Presentation.Portrait.stop('inventory')
	previewId = nil
end
AddEventHandler('volia:ui:interaction-state', function(data)
	overlayOpen = type(data) == 'table' and data.overlayId == 'inventory'
	if not overlayOpen then stopPreview() end
end)
AddEventHandler('volia:player:character:loading', stopPreview)
Volia.UI.callback('inventory-preview', function(data, done)
	if type(data) ~= 'table' or type(data.viewId) ~= 'string' or #data.viewId > 80 then
		return done({ok=false,cancelled=true})
	end
	if data.enabled == false then
		if previewId == data.viewId then stopPreview() end
		return done({ok=true})
	end
	if not overlayOpen or not Volia.UI.isScreenActive('game') or not Volia.Player.CharacterSession.getId()
		or not Volia.Player.Actions.allows('overlay:inventory') then return done({ok=false,cancelled=true}) end
	local ok = Volia.Presentation.Portrait.start('inventory',PlayerPedId(),data.bounds)
	if ok then previewId = data.viewId end
	done({ok=ok,error=not ok and 'Не вдалося відкрити рендер персонажа.' or nil})
end)

Volia.UI.callback('inventory-preview-rotate',function(data,done)
	local valid=type(data)=='table' and type(previewId)=='string' and data.viewId==previewId and overlayOpen
		and Volia.UI.isScreenActive('game') and Volia.Player.Actions.allows('overlay:inventory')
	done({ok=valid and Volia.Presentation.Portrait.rotate('inventory',data.deltaX) or false})
end)
