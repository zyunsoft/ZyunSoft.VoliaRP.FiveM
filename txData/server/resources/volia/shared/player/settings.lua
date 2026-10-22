Volia = Volia or {}
Volia.Player = Volia.Player or {}

Volia.Player.Settings = {
	RequestEvent = 'volia:user-settings:request',
	SnapshotEvent = 'volia:user-settings:snapshot',
	ChangedEvent = 'volia:user-settings:changed',
}

-- JSON values shared by setting validation and change detection.
function Volia.Player.Settings.valuesEqual(first, second)
	if first == json.null then
		first = nil
	end
	if second == json.null then
		second = nil
	end
	if first == second then
		return true
	end
	if type(first) ~= 'table' or type(second) ~= 'table' then
		return false
	end
	for key, value in pairs(first) do
		if not Volia.Player.Settings.valuesEqual(value, second[key]) then
			return false
		end
	end
	for key, value in pairs(second) do
		if not Volia.Player.Settings.valuesEqual(first[key], value) then
			return false
		end
	end
	return true
end
