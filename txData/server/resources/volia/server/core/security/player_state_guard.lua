-- Server-side middleware для перевірки доступу до player events.
-- Клієнт не може надати власний source або власний player state.

VoliaPlayerStateGuard = {}

local function matchesExpected(state, requirements)
    if requirements == nil then
        return true
    end

    local function matches(value, expected)
        if type(expected) == "table" then
            return expected[value] == true
        end

        return value == expected
    end

    if requirements.lifecycle ~= nil and not matches(state.lifecycle, requirements.lifecycle) then
        return false
    end

    if requirements.authorization ~= nil and not matches(state.authorization, requirements.authorization) then
        return false
    end

    if requirements.spawnStatus ~= nil
        and (state.spawn == nil or not matches(state.spawn.status, requirements.spawnStatus)) then
        return false
    end

    if requirements.accessProfile ~= nil
        and (state.world == nil or not matches(state.world.accessProfile, requirements.accessProfile)) then
		return false
	end

	if requirements.characterStatus ~= nil
		and (state.character == nil or not matches(state.character.status, requirements.characterStatus)) then
        return false
    end

    return true
end

function VoliaPlayerStateGuard.require(playerSource, requirements)
    local playerState = VoliaPlayerStateStore.get(playerSource)
    if playerState == nil then
        return false, "Стан гравця ще не ініціалізований", nil
    end

    if not matchesExpected(playerState, requirements) then
        return false, "Дія недоступна у поточному стані гравця", playerState
    end

    return true, nil, playerState
end
