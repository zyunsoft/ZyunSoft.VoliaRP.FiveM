local function create(scenario)
    local settings = scenario.subject
    local position = scenario.stage.position
    if not VoliaPreviewActor.requestModel(settings.model) then return nil end

    SetPlayerModel(PlayerId(), joaat(settings.model))
    SetModelAsNoLongerNeeded(joaat(settings.model))
    Wait(0)

    if settings.teleport then
        VoliaPreviewWorld.load(scenario.stage)
        ---@diagnostic disable-next-line: param-type-mismatch
        NetworkResurrectLocalPlayer(position.x, position.y, position.z, position.heading, true, false)
        Wait(0)
        local ped = PlayerPedId()
        SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
        SetEntityHeading(ped, position.heading)
        VoliaPreviewWorld.load(scenario.stage, ped)
    end

    local ped = PlayerPedId()
    VoliaPreviewActor.applyConstraints(ped, settings, false)
    if not VoliaPreviewActor.applyHeadBlend(ped, settings.headBlend) then return nil end
    return { entity = ped }
end

local function enforce(context, scenario)
    VoliaPreviewActor.applyConstraints(context.entity, scenario.subject, true)
end

local function cameraTarget(context, scenario)
    local ped = context.entity
    local camera = scenario.stage.camera
    local target = GetPedBoneCoords(ped, scenario.subject.cameraBone, 0.0, 0.0, 0.0)
    local position = GetOffsetFromEntityInWorldCoords(ped, camera.offsetX or 0.0, -camera.distance, 0.0)
    return target, position
end

local function cleanup(context)
    VoliaPreviewActor.restore(context.entity)
end

VoliaRegisterPreviewSubject('ped', {
    create = create,
    enforce = enforce,
    cameraTarget = cameraTarget,
    cleanup = cleanup
})
