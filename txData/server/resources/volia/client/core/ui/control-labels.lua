-- One native control label resolver for menus, minigames and HUD hints.
local specialLabels = {
	b_1000='Shift', b_1002='Tab', b_1003='Enter', b_1004='⌫',
	b_1013='Ctrl', b_1015='Alt', b_2000='Space',
}
for index=1,24 do specialLabels['b_'..(169+index)]='F'..index end

function Volia.UI.controlKey(control, fallback)
	if control == nil then return fallback end
	local ok, label = pcall(GetControlInstructionalButton, 0, control, true)
	if not ok or type(label)~='string' or label=='' then return fallback end
	return label:match('^t_(.+)$') or specialLabels[label] or fallback
end
