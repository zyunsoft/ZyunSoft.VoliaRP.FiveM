local State = Volia.ServiceClient.Server.State
local Cache = State.Cache
local records = {}

local function normalizeId(id)
	return tostring(id or 'global')
end

local function getKey(scope, id)
	return ('%s:%s'):format(scope, normalizeId(id))
end

---@class StateSnapshot
---@field scope string
---@field id string
---@field revision integer
---@field state table
---@field userId string|nil
---@field updatedAt string|nil

---@param scope string
---@param id string|number|nil
---@return StateSnapshot|nil
function State.get(scope, id)
	return records[getKey(scope, id)]
end

---@return StateSnapshot|nil
function State.getServer()
	return State.get(State.SERVER_SCOPE, 'global')
end

---@param id string|number
---@return StateSnapshot|nil
function State.getUser(id)
	return State.get('user', id)
end

---@param id string|number
---@return StateSnapshot|nil
function State.getCharacter(id)
	return State.get('character', id)
end

---@param snapshot StateSnapshot
function Cache.store(snapshot)
	records[getKey(snapshot.scope, snapshot.id)] = snapshot
end

---@param scope string
---@param id string|number|nil
function Cache.remove(scope, id)
	records[getKey(scope, id)] = nil
end

function Cache.clear()
	records = {}
end
