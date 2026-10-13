Volia = Volia or {}
Volia.ServiceClient = Volia.ServiceClient or {}
Volia.ServiceClient.Core = Volia.ServiceClient.Core or {}

local Logger = {}
local levelColors = {
	INFO = '^2',
	WARN = '^3',
	ERROR = '^1',
}

local function writeLog(level, message)
	print(('%s[%s]^7 %s'):format(levelColors[level] or '^7', level, tostring(message)))
end

function Logger.info(message)
	writeLog('INFO', message)
end

function Logger.warn(message)
	writeLog('WARN', message)
end

Logger.warning = Logger.warn

function Logger.error(message)
	writeLog('ERROR', message)
end

Volia.Logger = Logger
Volia.ServiceClient.Core.Logger = Logger
