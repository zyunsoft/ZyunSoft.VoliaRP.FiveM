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

local function synchronizeCharacterPlayerState(playerSource, selection, openEditor)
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
        elseif currentStatus == "editing" or currentStatus == "naming" then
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

    local accessProfile = characterStatus == "editing" and "character_editor" or "character_selection"
    local worldArea = characterStatus == "editing" and "character_creation" or "character_selection"
    local changed, result = VoliaPlayerStateDispatcher.apply(
        playerSource,
        {
            characterStatus = characterStatus,
            characterDraftId = draftId,
            characterDraftVersion = draftVersion,
            characterGender = gender,
            accessProfile = accessProfile,
            worldArea = worldArea
        },
        "синхронізація персонажа")

    if not changed and type(result) == "string"
        and result ~= "Стан гравця вже актуальний" then
        print(("[Volia] Не вдалося синхронізувати стан персонажа гравця %s: %s")
            :format(tostring(playerSource), result))
    end
    if draftId == nil then
        VoliaPlayerStateDispatcher.clearCharacterDraftId(playerSource, "драфт не активний")
        VoliaPlayerStateDispatcher.clearCharacterDraftVersion(playerSource, "драфт не активний")
    end
    if gender == nil then
        VoliaPlayerStateDispatcher.clearCharacterGender(playerSource, "стать ще не обрана")
    end
end

local function requestSelection(playerSource, respond, openEditor, afterSelection)
    local session = getSession(playerSource, respond)
    if session == nil then return end

    ServiceClient.get(
        ("/api/server/characters/selection?userId=%s"):format(tostring(session.userId)),
        function(selection, error)
            if error ~= nil or not VoliaContracts.isCharacterSelection(selection) then
                respond(false, error and error.message or "Service повернув некоректний стан персонажа")
                return
            end

            synchronizeCharacterPlayerState(playerSource, selection, openEditor == true)

            -- Preview запускається лише для активного драфта. Дані приходять із
            -- Service, а не з клієнта, тому клієнт не може підмінити модель чи
            -- параметри обличчя через NUI.
            local synchronizedState = VoliaPlayerStateStore.get(playerSource)
            local editorActive = synchronizedState ~= nil
                and synchronizedState.character ~= nil
                and (synchronizedState.character.status == "editing"
                    or synchronizedState.character.status == "naming")
            if editorActive and selection.status == "draft" and selection.draft ~= nil
                and type(selection.draft.data) == "table" then
                local moved, moveError = VoliaPlayerWorld.enterCharacterPreview(playerSource)
                if not moved and moveError ~= "Світ preview вже активний"
                    and moveError ~= "Світ гравця вже актуальний" then
                    respond(false, moveError or "Не вдалося відкрити ізольований редактор")
                    return
                end
                previewStopSent[playerSource] = false
                TriggerClientEvent("volia:character:preview", playerSource, selection.draft.data)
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
            if afterSelection ~= nil then
                local completed, completionError = afterSelection(selection)
                if completed == false then
                    respond(false, completionError or "Не вдалося завершити переміщення гравця")
                    return
                end
            end
            respond(true, "Стан персонажа отримано", selection)
        end)
end

VoliaRequestDispatcher.register(
    "character.getSelection",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, _, _, respond)
        requestSelection(playerSource, respond)
    end)

VoliaRequestDispatcher.register(
    "character.restartDraft",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, _, _, respond)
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
                requestSelection(playerSource, respond, false)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.startDraft",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, payload, _, respond)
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
                requestSelection(playerSource, respond, true)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.select",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, payload, _, respond)
        if type(payload) ~= "table" or type(payload.characterId) ~= "number" or payload.characterId <= 0 then
            respond(false, "Некоректний ідентифікатор персонажа")
            return
        end

        local changed, reason = VoliaPlayerStateDispatcher.apply(
            playerSource,
            {
                characterStatus = "selected",
                characterDraftId = nil,
                characterDraftVersion = nil,
                accessProfile = "player",
                worldArea = "gameplay"
            },
            "персонаж обраний")
        if not changed and type(reason) == "string" and reason ~= "Стан гравця вже актуальний" then
            respond(false, reason)
            return
        end
        local moved, moveError = VoliaPlayerWorld.enterGameplay(playerSource)
        if not moved then
            respond(false, moveError or "Не вдалося перейти до ігрового світу")
            return
        end
        TriggerClientEvent("volia:character:previewStop", playerSource)
        previewStopSent[playerSource] = true
        respond(true, "Персонажа обрано")
    end)

local function transitionDraftEditorState(playerSource, nextStatus, respond)
    local state = VoliaPlayerStateStore.get(playerSource)
    if state == nil or state.character == nil or state.character.draftId == nil then
        respond(false, "Активний драфт персонажа не знайдено")
        return
    end

    local changed, reason = VoliaPlayerStateDispatcher.apply(
        playerSource,
        {
            characterStatus = nextStatus,
            accessProfile = "character_editor",
            worldArea = "character_creation"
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
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, _, _, respond)
        transitionDraftEditorState(playerSource, "naming", respond)
    end)

VoliaRequestDispatcher.register(
    "character.resumeEditing",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, _, _, respond)
        transitionDraftEditorState(playerSource, "editing", respond)
    end)

VoliaRequestDispatcher.register(
    "character.leaveEditor",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, _, _, respond)
        local changed, reason = VoliaPlayerStateDispatcher.apply(
            playerSource,
            {
                characterStatus = "ready",
                accessProfile = "character_selection",
                worldArea = "character_selection"
            },
            "вихід з редактора")
        if not changed and reason ~= "Стан гравця вже актуальний" then
            respond(false, reason)
            return
        end
        requestSelection(playerSource, respond, false)
    end)

VoliaRequestDispatcher.register(
    "character.updateDraft",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, payload, _, respond)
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
                requestSelection(playerSource, respond, true)
            end)
    end)

VoliaRequestDispatcher.register(
    "character.finalizeDraft",
    { lifecycle = "authorized", authorization = "authorized" },
    function(playerSource, payload, _, respond)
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
                requestSelection(playerSource, respond, false, function(selection)
                    if selection.status ~= "ready" then
                        return true
                    end
                    local moved, moveError = VoliaPlayerWorld.enterGameplay(playerSource)
                    if not moved then
                        print(("[Volia] Не вдалося перемістити гравця %s до ігрового світу: %s")
                            :format(tostring(playerSource), tostring(moveError)))
                        return false, moveError
                    end
                    return true
                end)
            end)
    end)
