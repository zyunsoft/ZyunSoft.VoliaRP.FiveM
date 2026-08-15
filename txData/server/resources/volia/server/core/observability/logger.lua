-- Logging__Level: debug | info | warn | error | none.

VoliaLogger = {}

local levels = {
    debug = 10,
    info = 20,
    warn = 30,
    error = 40,
    none = 100
}

local configuredLevel = string.lower(GetConvar("Logging__Level", "warn"))
local threshold = levels[configuredLevel] or levels.warn

local function write(level, message)
    if levels[level] < threshold then return end
    print(("[Volia] [%s] %s"):format(string.upper(level), tostring(message)))
end

function VoliaLogger.debug(message)
    write("debug", message)
end

function VoliaLogger.info(message)
    write("info", message)
end

function VoliaLogger.warn(message)
    write("warn", message)
end

function VoliaLogger.error(message)
    write("error", message)
end
