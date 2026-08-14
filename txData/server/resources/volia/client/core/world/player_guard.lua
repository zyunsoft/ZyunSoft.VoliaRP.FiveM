-- Координує застосування політик доступу до світу.

VoliaPlayerGuard = {}

local appliedRevision = nil
local previousEffects = {}
local controlsBlocked = false

local function resolveEffects(policy)
    local requestedEffects = policy == nil and {} or policy.effects
    local hasEffects = next(requestedEffects) ~= nil or next(previousEffects) ~= nil

    if not hasEffects then
        return nil
    end

    return requestedEffects
end

local function acknowledgeAppliedState(state)
    if state == nil or state.revision == appliedRevision then
        return
    end

    appliedRevision = state.revision
    TriggerServerEvent("volia:player-state:applied", state.revision)
end

local function applyState(playerState)
    local policy = VoliaPlayerGuardPolicy.resolve(playerState)
    local effects = resolveEffects(policy)

    if effects ~= nil then
        previousEffects = VoliaPlayerEffectReconciler.reconcile(effects, previousEffects)
        controlsBlocked = effects["player.controls"] == false
        acknowledgeAppliedState(playerState)
    else
        controlsBlocked = false
        acknowledgeAppliedState(playerState)
    end
end

function VoliaPlayerGuard.onStateChanged(state)
    applyState(state)
end

function VoliaPlayerGuard.reset()
    previousEffects = VoliaPlayerEffectReconciler.reconcile({}, previousEffects)
    controlsBlocked = false
    appliedRevision = nil
end

CreateThread(function()
    while true do
        if controlsBlocked then
            DisableAllControlActions(0)
            Wait(0)
        else
            Wait(250)
        end
    end
end)
