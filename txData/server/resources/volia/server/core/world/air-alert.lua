local airAlert = Volia.World.AirAlert

---@param status string|nil
---@return boolean
function airAlert.publish(status)
	if status == nil then
		GlobalState[airAlert.StateKey] = { enabled = false }
		return true
	end

	if airAlert.Statuses[status] ~= true then
		Volia.Logger.error(('Не вдалося оновити повітряну тривогу: невідомий стан %s.'):format(
			tostring(status)))
		return false
	end

	GlobalState[airAlert.StateKey] = {
		enabled = true,
		status = status,
	}
	return true
end
