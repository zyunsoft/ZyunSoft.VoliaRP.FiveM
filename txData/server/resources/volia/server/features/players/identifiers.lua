-- Єдине server-side джерело зовнішніх ідентифікаторів активного FiveM-гравця.

VoliaPlayerIdentifiers = {}

local function removePrefix(value, prefix)
    if type(value) ~= "string" then
        return nil
    end

    return value:sub(1, #prefix) == prefix and value:sub(#prefix + 1) or value
end

function VoliaPlayerIdentifiers.resolve(playerSource)
    local socialClubId = removePrefix(GetPlayerIdentifierByType(playerSource, "license"), "license:")
    if not VoliaContracts.isNonEmptyString(socialClubId, 128) then
        return nil, "Не вдалося визначити ідентифікатор Rockstar"
    end

    local discordId = removePrefix(GetPlayerIdentifierByType(playerSource, "discord"), "discord:")
    if discordId ~= nil and not VoliaContracts.isNonEmptyString(discordId, 64) then
        return nil, "Некоректний ідентифікатор Discord"
    end

    return {
        socialClubId = socialClubId,
        discordId = discordId
    }
end
