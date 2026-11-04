Volia.ContextMenus = {}
local Menus = Volia.ContextMenus
local definitions = {}
local contextProviders = {}
function Menus.registerContextProvider(id, provider)
	assert(type(id)=='string' and type(provider)=='function' and not contextProviders[id], 'Duplicate context provider')
	contextProviders[id]=provider
	return function() if contextProviders[id]==provider then contextProviders[id]=nil end end
end
local activeMenuId
local stripMenuId, releaseControls, stripSessionKey
local function yes(value) return value == true or value == 1 end
local closeStrip, startStripInput
-- GTA routes the same mouse buttons through different actions for drivers, passengers and pilots.
local mouseSelect={237,24,69,92,106,122,135,257,329}
local mouseBack={238,25,68,70,91,114,330,331}
local numberControls={157,158,160,164,165}
local stripControls={241,242,14,15,16,17,81,82,96,97,99,115,261,262,200,322}
for _,controls in ipairs({mouseSelect,mouseBack,numberControls}) do for _,control in ipairs(controls) do stripControls[#stripControls+1]=control end end
local function justPressed(controls)
 for _,control in ipairs(controls) do if yes(IsDisabledControlJustPressed(0,control)) then return true end end
 return false
end
local activationBinding
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	if binding.event == 'volia:context-menu:target:toggle' then activationBinding = binding; break end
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
	return function()
		if definitions[id] ~= definition then return end
		if stripMenuId == id then closeStrip() end
		definitions[id] = nil
	end
end
local function allowed(id)
	if Volia.Player.Actions and not Volia.Player.Actions.allows('context-menu') then return false end
	local definition = definitions[id]
	if stripMenuId == id and type(definition and definition.sessionKey)=='function' then
		local ok,key=pcall(definition.sessionKey)
		if not ok or key~=stripSessionKey then return false end
	end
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
	local key = Volia.UI.controlKey(definition and definition.control, 'M')
	local activateKey = Volia.UI.controlKey(activationBinding and activationBinding.control, 'E')
	local context = {}
	if available and type(definition.context) == 'function' then
		local ok, value = pcall(definition.context)
		if ok and type(value) == 'table' then context = value else
			available = false
			Volia.Logger.error(('Не вдалося отримати контекст меню %s: %s'):format(id,tostring(value)))
		end
	end
	for key, provider in pairs(contextProviders) do
		local ok,value=pcall(provider,id)
		if ok then context[key]=value else Volia.Logger.error(('Context provider %s failed: %s'):format(key,tostring(value))) end
	end
	return { menuId = id, presentation = definition and definition.presentation, allowed = available, toggleKey = key, activateKey = definition and definition.presentation=='strip' and 'ЛКМ' or activateKey, context = context,
		backKey = definition and definition.presentation=='strip' and 'ПКМ' or 'S',
		favoriteKey = definition and definition.presentation=='strip' and Volia.UI.bindingKey('volia_context_favorite') or 'F4',
		validateBeforeAction = definition and (definition.validateBeforeAction == true or definition.maxDistance ~= nil) or false }
end
function Menus.toggle(id)
	if definitions[id] == nil then Volia.Logger.error('Контекстне меню не зареєстроване: '..tostring(id));return end
	local snapshot = state(id)
	if definitions[id].presentation == 'strip' then
		if stripMenuId == id then closeStrip(); return end
		if not snapshot.allowed then return end
		local key
		if type(definitions[id].sessionKey)=='function' then
			local ok,value=pcall(definitions[id].sessionKey)
			if not ok then Volia.Logger.error('Не вдалося визначити сесію меню: '..tostring(value));return end
			key=value
		end
		closeStrip()
		releaseControls = Volia.UI.acquireGameplayControls('context-menu', stripControls)
		if not releaseControls then return end
		stripMenuId, activeMenuId = id, id
		stripSessionKey = key
		startStripInput()
		snapshot.open = true
	end
	if snapshot.allowed then Volia.UI.send({ type = 'ui:context-menu', payload = snapshot }) end
end
AddEventHandler('volia:ui:interaction-state', function(data)
	if stripMenuId then return end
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

closeStrip = function()
	if not stripMenuId then return end
	local id=stripMenuId
	stripMenuId,activeMenuId,stripSessionKey=nil,nil,nil
	if releaseControls then releaseControls();releaseControls=nil end
	Volia.UI.consumeGameplayControls(mouseSelect,0,true)
	Volia.UI.consumeGameplayControls(mouseBack,0,true)
	Volia.UI.send({type='ui:context-menu',payload={menuId=id,presentation='strip',allowed=false}})
end
-- Release either presentation before handing input to a different interaction.
function Menus.close()
	if stripMenuId then return closeStrip() end
	local id = activeMenuId
	activeMenuId = nil
	if id then Volia.UI.send({type='ui:context-menu',payload={menuId=id,allowed=false}}) end
end
AddEventHandler('volia:player:character:loading', Menus.close)
function Menus.refresh(id)
	if stripMenuId~=id then return end
	local snapshot=state(id);snapshot.open=true
	if not snapshot.allowed then closeStrip() else Volia.UI.send({type='ui:context-menu',payload=snapshot}) end
end
Volia.UI.callback('context-menu-state',function(_,done)
	local snapshot=stripMenuId and state(stripMenuId) or nil
	if snapshot then snapshot.open=true end
	done({ok=true,menu=snapshot})
end)
startStripInput = function()
 local lease=releaseControls
 CreateThread(function()
	local lastCheck=0
	while stripMenuId and releaseControls==lease do
		if stripMenuId then
			if not Volia.UI.isGameplayInputAvailable() or Volia.Clock.elapsed(lastCheck)>=200 then
				lastCheck=GetGameTimer()
				if not Volia.UI.isGameplayInputAvailable() or not allowed(stripMenuId) then closeStrip() end
			end
			if stripMenuId then
				local action,index
				if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322)) then
					Volia.UI.consumePausePress();closeStrip()
				elseif justPressed(mouseSelect) then action='activate'
				elseif justPressed(mouseBack) then action='back'
				elseif yes(IsDisabledControlJustPressed(0,241)) then action='previous'
				elseif yes(IsDisabledControlJustPressed(0,242)) then action='next' end
				if not action then
     for slot,control in ipairs(numberControls) do
      if yes(IsDisabledControlJustPressed(0,control)) then action='select';index=slot;break end
     end
    end
    if action and stripMenuId then Volia.UI.send({type='ui:context-menu-input',payload={menuId=stripMenuId,action=action,index=index}}) end
			end
		end
		Wait(0)
	end
 end)
end
AddEventHandler('onClientResourceStop',function(resource) if resource==GetCurrentResourceName() then closeStrip() end end)

AddEventHandler('volia:context-menu:favorite',function() if stripMenuId and Menus.canAct(stripMenuId) then Volia.UI.send({type='ui:context-menu-input',payload={menuId=stripMenuId,action='favorite'}}) end end)
