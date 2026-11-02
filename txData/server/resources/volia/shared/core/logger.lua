Volia = Volia or {}

local Logger = {}
local levels = { DEBUG = 10, INFO = 20, WARN = 30, ERROR = 40 }
local levelColors = {
	DEBUG = '^5',
	INFO = '^2',
	WARN = '^3',
	ERROR = '^1',
}

local function writeLog(level, message)
	local configured = string.upper(GetConvar('volia_logLevel', 'info'))
	if levels[level] < (levels[configured] or levels.INFO) then return end
	print(('%s[%s]^7 %s'):format(levelColors[level] or '^7', level, tostring(message)))
end

function Logger.debug(message)
	writeLog('DEBUG', message)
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
