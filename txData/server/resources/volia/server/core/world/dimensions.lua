-- Єдиний менеджер routing dimensions сервера.
-- Dimension є логічною сутністю, а bucket — її технічним представленням у FiveM.

VoliaDimensionManager = {}

local firstDynamicDimensionId = 1000
local nextDimensionId = firstDynamicDimensionId
local dimensions = {}
local personalDimensionsByPlayer = {}

local function validateType(dimensionType)
    assert(type(dimensionType) == "string" and dimensionType ~= "", "Тип dimension не може бути порожнім")
end

local function allocateId()
    repeat
        local dimensionId = nextDimensionId
        nextDimensionId = nextDimensionId + 1
        if nextDimensionId > 2147483647 then
            nextDimensionId = firstDynamicDimensionId
        end
        if dimensions[dimensionId] == nil then
            return dimensionId
        end
    until false
end

function VoliaDimensionManager.allocate(dimensionType, owner)
    validateType(dimensionType)

    local dimensionId = allocateId()
    local dimension = {
        id = dimensionId,
        type = dimensionType,
        owner = owner
    }

    dimensions[dimensionId] = dimension
    return dimension
end

function VoliaDimensionManager.allocatePersonal(playerSource)
    assert(type(playerSource) == "number", "Для персонального dimension потрібен source гравця")

    local previousDimension = personalDimensionsByPlayer[playerSource]
    if previousDimension ~= nil then
        VoliaDimensionManager.release(previousDimension.id)
    end

    local dimension = VoliaDimensionManager.allocate("personal", playerSource)
    personalDimensionsByPlayer[playerSource] = dimension
    return dimension
end

function VoliaDimensionManager.get(dimensionId)
    return dimensions[dimensionId]
end

function VoliaDimensionManager.release(dimensionId)
    local dimension = dimensions[dimensionId]
    if dimension == nil then
        return false
    end

    dimensions[dimensionId] = nil

    if dimension.type == "personal" and personalDimensionsByPlayer[dimension.owner] == dimension then
        personalDimensionsByPlayer[dimension.owner] = nil
    end

    return true
end

function VoliaDimensionManager.releasePersonal(playerSource)
    local dimension = personalDimensionsByPlayer[playerSource]
    if dimension == nil then
        return false
    end

    return VoliaDimensionManager.release(dimension.id)
end
