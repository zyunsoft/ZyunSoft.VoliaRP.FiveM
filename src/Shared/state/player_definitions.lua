-- Спільний контракт стану гравця.

VoliaPlayerStateDefinitions = {
    lifecycle = {
        guest = {
            authenticating = true,
            disconnected = true
        },
        authenticating = {
            authorized = true,
            guest = true,
            disconnected = true
        },
        authorized = {
            guest = true,
            disconnected = true
        },
        disconnected = {}
    },
    authorization = {
        required = {
            pending = true,
            denied = true,
            session_terminated = true
        },
        pending = {
            authorized = true,
            denied = true,
            required = true,
            session_terminated = true
        },
        authorized = {
            expired = true,
            required = true
        },
        denied = {
            pending = true,
            required = true,
            session_terminated = true
        },
        expired = {
            pending = true,
            required = true,
            session_terminated = true
        },
        session_terminated = {
            pending = true,
            required = true,
            denied = true
        }
    },
    authorizationFailure = {
        none = {
            cancelled = true,
            expired = true,
            failed = true,
            session_terminated = true
        },
        cancelled = { none = true },
        expired = { none = true },
        failed = { none = true },
        session_terminated = { none = true }
    },
    spawn = {
        not_spawned = {
            spawning = true
        },
        spawning = {
            spawned = true,
            not_spawned = true
        },
        spawned = {
            not_spawned = true
        }
    }
}

function VoliaCreateGuestPlayerState(playerSource, sessionGeneration)
    return {
        source = playerSource,
        revision = 0,
        lifecycle = "guest",
        authorization = "required",
        authorizationFailure = "none",
        character = nil,
        spawn = {
            status = "not_spawned"
        },
        world = {
            area = "authentication",
            accessProfile = "guest",
            dimension = {
                id = nil,
                type = "personal",
                owner = playerSource
            },
            bucket = nil
        },
        sessionGeneration = sessionGeneration,
        updatedAt = os.time()
    }
end
