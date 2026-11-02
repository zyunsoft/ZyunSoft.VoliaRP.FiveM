local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local configured, messages = 'info', {}
e.GetConvar = function(name, default)
	assert(name == 'volia_logLevel' and default == 'info')
	return configured
end
e.print = function(message) messages[#messages+1] = message end
r.load('shared/core/logger.lua')
local logger = e.Volia.Logger
logger.debug('preview revision')
assert(#messages == 0, 'Routine diagnostics are disabled by default')
logger.info('service restored')
logger.warn('service unavailable')
logger.error('write failed')
assert(#messages == 3 and messages[3]:find('ERROR'), 'Operational warnings and errors stay visible')
configured = 'DEBUG'
logger.debug('details requested')
assert(#messages == 4 and messages[4]:find('DEBUG'), 'Diagnostics can be enabled without a restart')
configured = 'warn'
logger.info('routine')
logger.warning('important')
assert(#messages == 5 and messages[5]:find('WARN'), 'The shared threshold and warning alias apply consistently')
configured = 'invalid'
logger.debug('hidden')
logger.error('visible')
assert(#messages == 6, 'Invalid configuration safely falls back to info')
print('PASS: quiet defaults, shared levels, live diagnostics and visible errors')
