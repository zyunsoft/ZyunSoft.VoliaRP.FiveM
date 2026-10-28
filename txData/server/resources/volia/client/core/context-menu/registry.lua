Volia.ContextMenus = {}
local Menus = Volia.ContextMenus
local definitions = {}
local activeMenuId
local function yes(value) return value == true or value == 1 end
local activationBinding
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	if binding.event == 'volia:context-menu:target:toggle' then activationBinding = binding; break end
end

local function controlKey(control, fallback)
	if control and type(GetControlInstructionalButton) == 'function' then
		local label = GetControlInstructionalButton(0, control, true)
		return type(label) == 'string' and label:match('^t_(.+)$') or fallback
	end
	return fallback
end

local function finite(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

-- Shared by context-menu lifecycle checks and actions that target the same entity.
function Menus.isTargetInRange(target, maxDistance, distanceMode, ped)
	if type(target) ~= 'number' or target == 0 or not yes(DoesEntityExist(target))
		or not finite(maxDistance) or maxDistance <= 0 then return false end
	ped = ped or PlayerPedId()
	if not yes(DoesEntityExist(ped)) then return false end
	local position = GetEntityCoords(ped)
	if not position or not finite(position.x) or not finite(position.y) or not finite(position.z) then return false end

	local distanceSquared = 0
	if distanceMode == 'bounds' then
		local point = GetOffsetFromEntityGivenWorldCoords(target, position.x, position.y, position.z)
		local minimum, maximum = GetModelDimensions(GetEntityModel(target))
		if not point or not minimum or not maximum then return false end
		for _, axis in ipairs({'x', 'y', 'z'}) do
			local value, low, high = point[axis], minimum[axis], maximum[axis]
			if not finite(value) or not finite(low) or not finite(high) or low > high then return false end
			local delta = value < low and low - value or value > high and value - high or 0
			distanceSquared = distanceSquared + delta * delta
		end
	else
		local point = GetEntityCoords(target)
		if not point then return false end
		for _, axis in ipairs({'x', 'y', 'z'}) do
			if not finite(point[axis]) then return false end
			distanceSquared = distanceSquared + (position[axis] - point[axis]) ^ 2
		end
	end
	return distanceSquared <= maxDistance * maxDistance
end

-- Distance rules live in the context-menu core so every target menu is checked
-- consistently while opening, while visible, and immediately before an action.
local function targetInRange(definition)
	if definition.maxDistance == nil then return true end
	local ok, target = pcall(definition.getTargetEntity)
	if not ok then return false end
	return Menus.isTargetInRange(target, definition.maxDistance, definition.distanceMode)
end

function Menus.register(id, definition)
	assert(type(id) == 'string' and definitions[id] == nil and type(definition) == 'table' and type(definition.canOpen) == 'function', 'Invalid context menu policy')
	assert(definition.maxDistance == nil or (finite(definition.maxDistance) and definition.maxDistance > 0
		and type(definition.getTargetEntity) == 'function'), 'Invalid context menu distance rule')
	assert(definition.distanceMode == nil or definition.distanceMode == 'entity' or definition.distanceMode == 'bounds', 'Invalid context menu distance mode')
	definitions[id] = definition
	return function() if definitions[id] == definition then definitions[id] = nil end end
end
local function allowed(id)
	local definition = definitions[id]
	if not definition or not Volia.UI.isScreenActive('game') then return false end
	local paused = IsPauseMenuActive()
	if paused == true or paused == 1 then return false end
	local distanceOk, inRange = pcall(targetInRange, definition)
	if not distanceOk or not inRange then return false end
	local ok, result = pcall(definition.canOpen, activeMenuId == id)
	return ok and result == true
end
local function state(id)
	local definition = definitions[id]
	local available = allowed(id)
	local key = controlKey(definition and definition.control, 'M')
	local activateKey = controlKey(activationBinding and activationBinding.control, 'E')
	local context = {}
	if available and type(definition.context) == 'function' then
		local ok, value = pcall(definition.context)
		if ok and type(value) == 'table' then context = value else available = false end
	end
	return { menuId = id, allowed = available, toggleKey = key, activateKey = activateKey, context = context,
		validateBeforeAction = definition and (definition.validateBeforeAction == true or definition.maxDistance ~= nil) or false }
end
function Menus.toggle(id)
	if definitions[id] == nil then return end
	local snapshot = state(id)
	if snapshot.allowed then Volia.UI.send({ type = 'ui:context-menu', payload = snapshot }) end
end
AddEventHandler('volia:ui:interaction-state', function(data)
	activeMenuId = data.overlayId == 'context-menu' and type(data.contextMenuId) == 'string' and data.contextMenuId or nil
end)
function Menus.canAct(id)
	return type(id) == 'string' and id == activeMenuId and allowed(id)
end
function Menus.activeTarget(id)
	if not Menus.canAct(id) then return nil end
	local definition = definitions[id]
	if not definition or type(definition.getTargetEntity) ~= 'function' then return nil end
	local ok, entity = pcall(definition.getTargetEntity)
	return ok and entity or nil
end
Volia.UI.callback('context-menu-validate', function(data, callback)
	local id = type(data) == 'table' and data.menuId or nil
	callback({ ok = true, allowed = Menus.canAct(id) })
end)
Volia.UI.registerOverlayGuard('context-menu', function()
	return activeMenuId ~= nil and allowed(activeMenuId)
end)
