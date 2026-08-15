-- Запити сторінки вибору та редактора персонажа.
-- UserId ніколи не береться з payload: джерелом є перевірена runtime-сесія.

local function getSession(playerSource, respond)
    local session = VoliaRuntimeSessionRegistry.getByPlayer(playerSource)
    if session == nil or type(session.userId) ~= "number" or session.userId <= 0 then
        respond(false, "Сесію користувача не знайдено")
        return nil
    end
    return session
end

local previewStopSent = {}

VoliaCharacterRequestRuntime = {}

function VoliaCharacterRequestRuntime.removePlayer(playerSource)
    previewStopSent[playerSource] = nil
end

local function hasExpectedPlayerState(playerSource, sessionGeneration, stateRevision)
    if not VoliaPlayerSession.isCurrent(playerSource, sessionGeneration) then return false end
    local state = VoliaPlayerStateStore.get(playerSource)
    return state ~= nil and state.revision == stateRevision
end

local function createCharacterProjection(playerSource, selection, openEditor)
    local characterStatus = "ready"
    local draftId = nil
    local draftVersion = nil
    local gender = nil
    if selection.status == "empty" then
        characterStatus = "gender_selection"
    elseif selection.status == "draft" then
        local currentState = VoliaPlayerStateStore.get(playerSource)
        local currentStatus = currentState ~= nil and currentState.character ~= nil
            and currentState.character.status or nil
        if openEditor == true then
            characterStatus = currentStatus == "naming" and "naming" or "editing"
        elseif openEditor == nil and (currentStatus == "editing" or currentStatus == "naming") then
            characterStatus = currentStatus
        else
            characterStatus = "ready"
        end
        draftId = selection.draft and selection.draft.id or nil
        draftVersion = selection.draft and selection.draft.version or nil
        local model = selection.draft and selection.draft.data and selection.draft.data.model
        gender = model and model.gender or nil
    elseif selection.character and selection.character.data then
        local model = selection.character.data.model
        gender = model and model.gender or nil
    end

    return {
        status = characterStatus,
        draftId = draftId,
        draftVersion = draftVersion,
        gender = gender
    }
end

local function requestSelection(
    playerSource,
    respond,
    openEditor,
    enterGameplay,
    expectedGeneration,
    expectedStateRevision,
    refreshPreview)
    expectedGeneration = expectedGeneration or VoliaPlayerSession.getGeneration(playerSource)
    local currentState = VoliaPlayerStateStore.get(playerSource)
    expectedStateRevision = expectedStateRevision or (currentState and currentState.revision)
    if not hasExpectedPlayerState(playerSource, expectedGeneration, expectedStateRevision) then
        respond(false, "Стан гравця вже змінився. Повторіть дію")
        return
    end
    local session = getSession(playerSource, respond)
    if session == nil then return end

    ServiceClient.get(
        ("/api/server/characters/selection?userId=%s"):format(tostring(session.userId)),
        function(selection, error)
            if not VoliaPlayerSession.isCurrent(playerSource, expectedGeneration) then return end
            if not hasExpectedPlayerState(playerSource, expectedGeneration, expectedStateRevision) then
                respond(false, "Стан гравця вже змінився. Повторіть дію")
                return
            end
            if error ~= nil or not VoliaContracts.isCharacterSelection(selection) then
                respond(false, error and error.message or "Service повернув некоректний стан персонажа")
                return
            end

            local character = createCharacterProjection(playerSource, selection, openEditor)

            -- Preview запускається лише для активного драфта. Дані приходять із
            -- Service, а не з клієнта, тому клієнт не може підмінити модель чи
            -- параметри обличчя через NUI.
            local editorActive = character.status == "editing" or character.status == "naming"
            if editorActive and selection.status == "draft" and selection.draft ~= nil
                and type(selection.draft.data) == "table" then
                local moved, moveError = VoliaPlayerWorld.enterCharacterPreview(playerSource)
                if not moved and moveError ~= "Світ preview вже активний"
                    and moveError ~= "Світ гравця вже актуальний" then
                    respond(false, moveError or "Не вдалося відкрити ізольований редактор")
                    return
                end
                previewStopSent[playerSource] = false
                -- Під час autosave клієнт уже показує найновіший локальний стан.
                -- Повторне надсилання підтвердженого, але потенційно старішого
                -- snapshot спричиняло короткий відкат волосся та overlays.
                if refreshPreview ~= false then
                    TriggerClientEvent("volia:character:preview", playerSource, selection.draft.data)
                end
            elseif enterGameplay == true and selection.status == "ready" then
                local moved, moveError = VoliaPlayerWorld.enterGameplay(playerSource)
                if not moved then
                    respond(false, moveError or "Не вдалося перейти до ігрового світу")
                    return
                end
                character.status = "selected"
                TriggerClientEvent("volia:character:previewStop", playerSource)
                previewStopSent[playerSource] = true
            else
                local moved, moveError = VoliaPlayerWorld.enterCharacterSelection(playerSource)
                if not moved and moveError ~= "Світ гравця вже актуальний" then
                    respond(false, moveError or "Не вдалося відкрити вибір персонажа")
                    return
                end
                if previewStopSent[playerSource] ~= true then
                    print(("[Volia] Зупиняємо character preview гравця %s: status=%s")
                        :format(tostring(playerSource), tostring(selection.status)))
                    TriggerClientEvent("volia:character:previewStop", playerSource)
                    previewStopSent[playerSource] = true
                end
            end

            local changed, stateError = VoliaPlayerStateDispatcher.setCharacter(
                playerSource,
                character,
                "синхронізація персонажа")
            if not changed and stateError ~= "Стан гравця вже актуальний" then
                respond(false, stateError or "Не вдалося синхронізувати стан персонажа")
                return
            end
            respond(true, "Стан персонажа отримано", selection)
        end)
end

VoliaRequestDispatcher.register(
    "character.getSelection",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { none = true, gender_selection = true, ready = true, editing = true, naming = true }
    },
    function(playerSource, _, state, respond)
        requestSelection(
            playerSource, respond, nil, nil,
            VoliaPlayerSession.getGeneration(playerSource), state.revision)
    end)

VoliaRequestDispatcher.register(
    "character.restartDraft",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { ready = true, editing = true, naming = true }
    },
    function(playerSource, _, state, respond)
        local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
        local session = getSession(playerSource, respond)
        if session == nil then return end
        ServiceClient.post(
            "/api/server/characters/draft/restart",
            { userId = session.userId },
            function(_, error)
                if error ~= nil then
                    respond(false, error.message or "Не вдалося почати налаштування спочатку")
                    return
                end
                requestSelection(playerSource, respond, false, nil, sessionGeneration, state.revision)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.startDraft",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { gender_selection = true, ready = true }
    },
    function(playerSource, payload, state, respond)
        local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
        local session = getSession(playerSource, respond)
        if session == nil then return end
        if type(payload) ~= "table" or type(payload.gender) ~= "number"
            or (payload.gender ~= 1 and payload.gender ~= 2) then
            respond(false, "Перед вибором персонажа потрібно обрати стать")
            return
        end

        ServiceClient.post(
            "/api/server/characters/draft",
            { userId = session.userId, gender = payload.gender },
            function(_, error)
                if error ~= nil then
                    respond(false, error.message or "Не вдалося створити драфт персонажа")
                    return
                end
                requestSelection(playerSource, respond, true, nil, sessionGeneration, state.revision)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.select",
    { lifecycle = "authorized", authorization = "authorized", characterStatus = "ready" },
    function(playerSource, payload, state, respond)
        local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
        if type(payload) ~= "table" or type(payload.characterId) ~= "number" or payload.characterId <= 0 then
            respond(false, "Некоректний ідентифікатор персонажа")
            return
        end

        local session = getSession(playerSource, respond)
        if session == nil then return end
        ServiceClient.get(
            ("/api/server/characters/selection?userId=%s"):format(tostring(session.userId)),
            function(selection, error)
                if not VoliaPlayerSession.isCurrent(playerSource, sessionGeneration) then return end
                if not hasExpectedPlayerState(playerSource, sessionGeneration, state.revision) then
                    respond(false, "Стан гравця вже змінився. Повторіть дію")
                    return
                end
                if error ~= nil or not VoliaContracts.isCharacterSelection(selection) then
                    respond(false, error and error.message or "Service повернув некоректний стан персонажа")
                    return
                end
                if selection.status ~= "ready" or selection.character == nil
                    or selection.character.id ~= payload.characterId then
                    respond(false, "Персонаж недоступний для вибору")
                    return
                end

                local moved, moveError = VoliaPlayerWorld.enterGameplay(playerSource)
                if not moved then
                    respond(false, moveError or "Не вдалося перейти до ігрового світу")
                    return
                end
                local model = selection.character.data and selection.character.data.model
                local changed, stateError = VoliaPlayerStateDispatcher.setCharacter(playerSource, {
                    status = "selected",
                    draftId = nil,
                    draftVersion = nil,
                    gender = model and model.gender or nil
                }, "персонаж обраний")
                if not changed and stateError ~= "Стан гравця вже актуальний" then
                    respond(false, stateError)
                    return
                end
                TriggerClientEvent("volia:character:previewStop", playerSource)
                previewStopSent[playerSource] = true
                respond(true, "Персонажа обрано")
            end)
    end)

local function transitionDraftEditorState(playerSource, nextStatus, respond)
    local state = VoliaPlayerStateStore.get(playerSource)
    if state == nil or state.character == nil or state.character.draftId == nil then
        respond(false, "Активний драфт персонажа не знайдено")
        return
    end

    local changed, reason = VoliaPlayerStateDispatcher.setCharacter(
        playerSource,
        {
            status = nextStatus,
            draftId = state.character.draftId,
            draftVersion = state.character.draftVersion,
            gender = state.character.gender
        },
        nextStatus == "naming" and "перехід до імені" or "повернення до редагування")
    if not changed and reason ~= "Стан гравця вже актуальний" then
        respond(false, reason)
        return
    end
    respond(true, "Стан редактора оновлено")
end

VoliaRequestDispatcher.register(
    "character.beginNaming",
    { lifecycle = "authorized", authorization = "authorized", characterStatus = "editing" },
    function(playerSource, _, _, respond)
        transitionDraftEditorState(playerSource, "naming", respond)
    end)

VoliaRequestDispatcher.register(
    "character.resumeEditing",
    { lifecycle = "authorized", authorization = "authorized", characterStatus = "naming" },
    function(playerSource, _, _, respond)
        transitionDraftEditorState(playerSource, "editing", respond)
    end)

VoliaRequestDispatcher.register(
    "character.leaveEditor",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { editing = true, naming = true }
    },
    function(playerSource, _, state, respond)
        requestSelection(
            playerSource, respond, false, nil,
            VoliaPlayerSession.getGeneration(playerSource), state.revision)
    end)

VoliaRequestDispatcher.register(
    "character.updateDraft",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { editing = true, naming = true }
    },
    function(playerSource, payload, state, respond)
        local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
        local session = getSession(playerSource, respond)
        if session == nil then return end
        if type(payload) ~= "table"
            or type(payload.draftId) ~= "number" or payload.draftId <= 0
            or type(payload.version) ~= "number" or payload.version <= 0
            or type(payload.data) ~= "table" then
            respond(false, "Некоректні дані драфта персонажа")
            return
        end

        ServiceClient.put(
            ("/api/server/characters/draft/%s"):format(tostring(payload.draftId)),
            { userId = session.userId, version = payload.version, data = payload.data },
            function(_, error)
                if error ~= nil then
                    respond(false, error.message or "Не вдалося зберегти драфт персонажа")
                    return
                end
                requestSelection(playerSource, respond, true, nil, sessionGeneration, state.revision, false)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.finalizeDraft",
    {
        lifecycle = "authorized",
        authorization = "authorized",
        characterStatus = { editing = true, naming = true }
    },
    function(playerSource, payload, state, respond)
        local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
        local session = getSession(playerSource, respond)
        if session == nil then return end
        if type(payload) ~= "table" or type(payload.draftId) ~= "number" or payload.draftId <= 0 then
            respond(false, "Некоректний ідентифікатор драфта")
            return
        end

        ServiceClient.post(
            ("/api/server/characters/draft/%s/finalize"):format(tostring(payload.draftId)),
            { userId = session.userId },
            function(_, error)
                if error ~= nil then
                    respond(false, error.message or "Не вдалося завершити створення персонажа")
                    return
                end
                requestSelection(playerSource, respond, false, true, sessionGeneration, state.revision)
            end)
    end)
