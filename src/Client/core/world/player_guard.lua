-- Координує застосування політик доступу до світу.

VoliaPlayerGuard = {}

local appliedRevision = nil
local previousEffects = {}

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
        acknowledgeAppliedState(playerState)
    else
        acknowledgeAppliedState(playerState)
    end
end

function VoliaPlayerGuard.onStateChanged(state)
    applyState(state)
end

CreateThread(function()
    while true do
        local playerState = VoliaClientPlayerState.getSnapshot()
        local policy = VoliaPlayerGuardPolicy.resolve(playerState)
        local effects = resolveEffects(policy)

        if effects ~= nil then
            applyState(playerState)

            if effects["player.controls"] == false then
                Wait(0)
            else
                Wait(250)
            end
        else
            applyState(playerState)
            Wait(250)
        end
    end
end)
