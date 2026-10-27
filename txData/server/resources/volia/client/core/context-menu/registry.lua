Volia.ContextMenus = {}
local Menus = Volia.ContextMenus
local definitions = {}
local activeMenuId

function Menus.register(id, definition)
	assert(type(id) == 'string' and definitions[id] == nil and type(definition) == 'table' and type(definition.canOpen) == 'function', 'Invalid context menu policy')
	definitions[id] = definition
	return function() if definitions[id] == definition then definitions[id] = nil end end
end
local function allowed(id)
	local definition = definitions[id]
	if not definition or not Volia.UI.isScreenActive('game') then return false end
	local paused = IsPauseMenuActive()
	if paused == true or paused == 1 then return false end
	local ok, result = pcall(definition.canOpen, activeMenuId == id)
	return ok and result == true
end
local function state(id)
	local definition = definitions[id]
	local available = allowed(id)
	local key = 'M'
	if definition and definition.control and type(GetControlInstructionalButton) == 'function' then
		local label = GetControlInstructionalButton(0, definition.control, true)
		key = type(label) == 'string' and label:match('^t_(.+)$') or key
	end
	local context = {}
	if available and type(definition.context) == 'function' then
		local ok, value = pcall(definition.context)
		if ok and type(value) == 'table' then context = value else available = false end
	end
	return { menuId = id, allowed = available, toggleKey = key, context = context,
		validateBeforeAction = definition and definition.validateBeforeAction == true or false }
end
function Menus.toggle(id)
	if definitions[id] == nil then return end
	local snapshot = state(id)
	if snapshot.allowed then Volia.UI.send({ type = 'ui:context-menu', payload = snapshot }) end
end
AddEventHandler('volia:ui:interaction-state', function(data)
	activeMenuId = data.overlayId == 'context-menu' and type(data.contextMenuId) == 'string' and data.contextMenuId or nil
end)
Volia.UI.callback('context-menu-validate', function(data, callback)
	local id = type(data) == 'table' and data.menuId or nil
	callback({ ok = true, allowed = type(id) == 'string' and id == activeMenuId and allowed(id) })
end)
Volia.UI.registerOverlayGuard('context-menu', function()
	return activeMenuId ~= nil and allowed(activeMenuId)
end)
