VoliaPlayerGuard = {}

local policyResolver = VoliaPlayerGuardPolicy
local effectReconciler = VoliaPlayerEffectReconciler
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

local function applyState(playerState)
    local policy = policyResolver.resolve(playerState)
    local effects = resolveEffects(policy)

    if effects ~= nil then
        previousEffects = effectReconciler.reconcile(effects, previousEffects)
        controlsBlocked = effects["player.controls"] == false
    else
        controlsBlocked = false
    end
end

function VoliaPlayerGuard.onStateChanged(state)
    applyState(state)
end

function VoliaPlayerGuard.reset()
    previousEffects = effectReconciler.reconcile({}, previousEffects)
    controlsBlocked = false
end

function VoliaPlayerGuard.onResourceStop()
    previousEffects = {}
    controlsBlocked = false
end

CreateThread(function()
    while VoliaClientRuntime.isActive() do
        if controlsBlocked then
            DisableAllControlActions(0)
            Wait(0)
        else
            Wait(250)
        end
    end
end)
