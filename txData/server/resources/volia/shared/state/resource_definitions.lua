-- Спільний контракт стану, доступний server- і client-side ресурсу.

---@class VoliaResourceState
---@field revision integer
---@field resourceLifecycle string
---@field service string
---@field authorization string
---@field errors table<string, table|nil>
---@field updatedAt integer

VoliaStateDefinitions = {
    resourceLifecycle = {
        starting = {
            ready = true,
            degraded = true,
            stopping = true
        },
        ready = {
            degraded = true,
            stopping = true
        },
        degraded = {
            ready = true,
            stopping = true
        },
        stopping = {}
    },
    service = {
        disconnected = {
            connecting = true,
            degraded = true
        },
        connecting = {
            connected = true,
            degraded = true,
            disconnected = true
        },
        connected = {
            degraded = true,
            disconnected = true
        },
        degraded = {
            connecting = true,
            disconnected = true
        }
    },
    authorization = {
        unknown = {
            pending = true,
            denied = true
        },
        pending = {
            authorized = true,
            denied = true,
            unknown = true
        },
        authorized = {
            denied = true,
            unknown = true
        },
        denied = {
            pending = true,
            unknown = true
        }
    }
}

---@return VoliaResourceState
function VoliaCreateInitialState()
    return {
        revision = 0,
        resourceLifecycle = "starting",
        service = "disconnected",
        authorization = "unknown",
        errors = {
            service = nil,
            authorization = nil,
            resource = nil
        },
        updatedAt = os.time()
    }
end
