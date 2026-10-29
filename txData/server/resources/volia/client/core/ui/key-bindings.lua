local blockedControls = {}
local interactionControls = {}
local heldControls = {}
local function yes(value) return value == true or value == 1 end
local function isContextActive(binding)
	if binding.onFoot or binding.inVehicle then
		local ped = PlayerPedId()
		local inVehicle = yes(IsPedInAnyVehicle(ped, true))
		if binding.inVehicle and not inVehicle then return false end
		if binding.onFoot and (inVehicle or yes(IsPedGettingIntoAVehicle(ped))) then return false end
	end
	return true
end
local function isBindingActive(binding)
	return Volia.UI.isScreenActive(binding.screen) and isContextActive(binding)
end
local function activate(binding)
	if binding.overlay ~= nil then
		Volia.UI.toggleOverlay(binding.overlay)
	elseif Volia.UI.isGameplayInputAvailable() then
		for _, action in ipairs(binding.actions or {binding}) do
			if action.event and isContextActive(action) then TriggerEvent(action.event) end
		end
	end
end
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	if type(binding.control) == 'number' then
		interactionControls[#interactionControls + 1] = binding
	else
		local command = binding.releaseEvent and ('+' .. binding.command) or binding.command
		RegisterCommand(command, function()
			if not isBindingActive(binding) then return end
			activate(binding)
		end, false)
		if binding.releaseEvent then
			-- A release must reach its owner even if focus or the screen changed while held.
			RegisterCommand('-' .. binding.command, function() TriggerEvent(binding.releaseEvent) end, false)
		end
		RegisterKeyMapping(command, binding.label, 'keyboard', binding.key)
	end

	if type(binding.blockedControl) == 'number' then
		blockedControls[binding.blockedControl] = true
	end
end

if next(blockedControls) ~= nil or #interactionControls > 0 then
	CreateThread(function()
		while true do
			if Volia.UI.isGameplayInputAvailable() then
				for control in pairs(blockedControls) do
					DisableControlAction(0, control, true)
				end
			end
			local screenActive = false
			for _, binding in ipairs(interactionControls) do
				local eligible = isBindingActive(binding)
				if eligible then
					screenActive = true
					DisableControlAction(0, binding.control, true)
					local activated
					if binding.trigger == 'pressed' then
						activated = IsDisabledControlJustPressed(0, binding.control)
					else
						activated = IsDisabledControlJustReleased(0, binding.control)
					end
					if yes(activated) and not Volia.UI.isGameplayControlConsumed(binding.control) then
						if binding.releaseEvent and Volia.UI.isGameplayInputAvailable() then heldControls[binding] = true end
						activate(binding)
					end
					if heldControls[binding] and IsDisabledControlJustReleased(0, binding.control) then
						heldControls[binding] = nil
						TriggerEvent(binding.releaseEvent)
					end
				elseif heldControls[binding] then
					heldControls[binding] = nil
					TriggerEvent(binding.releaseEvent)
				end
			end
			Wait(screenActive and 0 or 250)
		end
	end)
end

local specialLabels={b_1000='Shift',b_1002='Tab',b_1003='Enter',b_1004='⌫',b_1013='Ctrl',b_1015='Alt',b_2000='Space'}
for index=1,24 do specialLabels['b_'..(169+index)]='F'..index end
function Volia.UI.controlKey(control,fallback)
 local label=GetControlInstructionalButton(0,control,true)
 return type(label)=='string' and (label:match('^t_(.+)$') or specialLabels[label] or label) or fallback
end
function Volia.UI.bindingKey(command)
 for _,binding in ipairs(Volia.UI.Contracts.keyBindings) do
  if binding.command==command then
   local registered=binding.releaseEvent and ('+'..command) or command
   return Volia.UI.controlKey(GetHashKey(registered) | 0x80000000,binding.key)
  end
 end
 return ''
end
