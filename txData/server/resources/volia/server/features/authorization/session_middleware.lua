-- Перевіряє server session через Service не частіше ніж раз на п'ять хвилин.

VoliaRequestDispatcher.use(function(context, next, respond)
    if context.requirements == nil or context.requirements.authorization ~= "authorized" then
        return next()
    end

    local session = VoliaRuntimeSessionRegistry.getByPlayer(context.playerSource)
    if session == nil then
        VoliaPlayerSession.resetToGuest(
            context.playerSource,
            "Локальна сесія авторизації відсутня",
            "session_terminated",
            "session_terminated")
        respond(false, "Потрібна авторизація")
        return
    end

    if VoliaRuntimeSessionRegistry.isValidationCurrent(context.playerSource) then
        context.session = session
        return next()
    end

    ServiceClient.post(
        "/api/server/authorization/session/validate",
        {
            sessionId = session.id,
            sessionSecret = session.secret
        },
        function(validation, error)
            if not VoliaPlayerSession.isCurrent(context.playerSource, context.sessionGeneration) then
                return
            end

            if error ~= nil or not VoliaContracts.isSessionValidation(validation)
                or not VoliaRuntimeSessionRegistry.markValidated(context.playerSource, validation) then
                VoliaRuntimeSessionRegistry.clearPlayer(context.playerSource)
                VoliaPlayerSession.resetToGuest(
                    context.playerSource,
                    "Identity-сесія більше не дійсна",
                    "session_terminated",
                    "session_terminated")
                respond(false, "Сесію завершено. Авторизуйтеся повторно")
                return
            end

            context.session = VoliaRuntimeSessionRegistry.getByPlayer(context.playerSource)
            next()
        end)
end)
