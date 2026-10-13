Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Appearance = Volia.Player.Appearance or {}
local Settings = Appearance.Settings
local Items = Appearance.Items
Volia.Player.Appearance = Appearance

---@param character table
---@param isCurrent fun(): boolean
---@return boolean
function Appearance.apply(character, isCurrent)
	if not isCurrent() or type(character) ~= 'table' then return false end
	if not Settings.apply(character) or not Items.apply(character) then return false end

	return isCurrent()
end
