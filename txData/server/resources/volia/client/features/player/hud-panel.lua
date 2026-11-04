local visible = true

local function publish()
	Volia.UI.send({
		type = 'ui:hud-panel-control',
		payload = { visible = visible, key = Volia.UI.bindingKey('volia_hud_panel') },
	})
end

AddEventHandler('volia:hud-panel:toggle', function()
	if not Volia.UI.isScreenActive('game') or not Volia.UI.isGameplayInputAvailable() then return end
	local config = Volia.Player.Settings.get('hudReferencePanel')
	if type(config) ~= 'table' or not config.enabled then return end
	visible = not visible
	publish()
end)

AddEventHandler('volia:ui:ready', publish)
AddEventHandler('volia:player:character:loading', function()
	visible = true
	publish()
end)

AddEventHandler('volia:user-settings:saved', function(name, config)
	if name ~= 'hudReferencePanel' then return end
	visible = type(config) == 'table' and config.enabled == true
	publish()
end)
