Volia = Volia or {}
Volia.Player = Volia.Player or {}
local Protection = {}
Volia.Player.Protection = Protection
local leases, baseline, stopped = {}, nil, false
local function boolean(value) return value == true or value == 1 end
local ragdollPed, ragdollBaseline
local function suppressesRagdoll()
	for _, lease in pairs(leases) do if lease.noRagdoll then return true end end
	return false
end
local function restoreRagdoll()
	if ragdollPed ~= nil and DoesEntityExist(ragdollPed) then SetPedCanRagdoll(ragdollPed, ragdollBaseline) end
	ragdollPed, ragdollBaseline = nil, nil
end
function Protection.refresh()
	if next(leases) ~= nil then SetPlayerInvincible(PlayerId(), true) end
	if suppressesRagdoll() then
		local ped = PlayerPedId()
		if ped ~= 0 and DoesEntityExist(ped) then
			if ragdollPed ~= ped then
				restoreRagdoll()
				ragdollPed, ragdollBaseline = ped, boolean(CanPedRagdoll(ped))
			end
			SetPedCanRagdoll(ped, false)
		end
	else restoreRagdoll() end
end
-- Query protection owned by other systems without releasing their leases.
function Protection.isActive(excludedOwners)
 if next(leases)==nil then return boolean(GetPlayerInvincible(PlayerId()))end
 if baseline==true then return true end
 for _,lease in pairs(leases)do
  if not excludedOwners or not excludedOwners[lease.owner]then return true end
 end
 return false
end
-- CanPedRagdoll can be false while seated even without a protection lease.
function Protection.isRagdollSuppressed() return suppressesRagdoll() end
function Protection.setCanRagdoll(ped, enabled)
    -- A model change can replace the ped before the next protection refresh.
    -- Resolve the active lease against the current ped before applying requests.
    if ped==PlayerPedId()and suppressesRagdoll()then Protection.refresh()end
	if ped == ragdollPed then
		ragdollBaseline = enabled
		SetPedCanRagdoll(ped, false)
	else SetPedCanRagdoll(ped, enabled) end
end
function Protection.acquire(owner, requirements)
	assert(type(owner) == 'string' and owner ~= '', 'Захист потребує власника')
	if stopped then return function() end end
	if next(leases) == nil then baseline = boolean(GetPlayerInvincible(PlayerId())) end
	local token = {}
	leases[token] = {owner=owner,noRagdoll=type(requirements)=='table' and requirements.noRagdoll==true}
	local ok, failure = pcall(Protection.refresh)
	if not ok then
		leases[token] = nil
		if next(leases) == nil then
			pcall(SetPlayerInvincible, PlayerId(), baseline == true)
			baseline = nil
		end
		pcall(Protection.refresh)
		error(failure)
	end
	return function()
		if leases[token] == nil then return end
		leases[token] = nil
		if next(leases) == nil then
			SetPlayerInvincible(PlayerId(), baseline == true)
			baseline = nil
		end
		Protection.refresh()
	end
end
function Protection.restore(value)
	if next(leases) == nil then SetPlayerInvincible(PlayerId(), boolean(value))
	else Protection.refresh() end
end
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	if baseline ~= nil then SetPlayerInvincible(PlayerId(), baseline) end
	leases, baseline = {}, nil
	restoreRagdoll()
end)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName == GetCurrentResourceName() then stopped = false end
end)
