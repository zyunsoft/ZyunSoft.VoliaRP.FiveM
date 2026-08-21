VoliaInterfaceFocus = {}

local owners = {}
local appliedMode = nil
local available = false

local function resolveMode()
    if not available then return "passive" end
    local overlay = false
    for _, mode in pairs(owners) do
        if mode == "exclusive" then return "exclusive" end
        if mode == "overlay" then overlay = true end
    end
    return overlay and "overlay" or "passive"
end

local function apply()
    local mode = resolveMode()
    if mode == appliedMode then return end
    appliedMode = mode
    local focused = mode ~= "passive"
    SetNuiFocus(focused, focused)
    SetNuiFocusKeepInput(mode == "overlay")
end

function VoliaInterfaceFocus.setAvailable(value)
    available = value == true
    apply()
end

function VoliaInterfaceFocus.set(owner, mode)
    if type(owner) ~= "string" or owner == "" then return false end
    if mode ~= "exclusive" and mode ~= "overlay" and mode ~= "passive" then return false end
    owners[owner] = mode == "passive" and nil or mode
    apply()
    return true
end

function VoliaInterfaceFocus.release(owner)
    if owners[owner] == nil then return false end
    owners[owner] = nil
    apply()
    return true
end

function VoliaInterfaceFocus.shutdown()
    owners = {}
    available = false
    appliedMode = nil
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end
