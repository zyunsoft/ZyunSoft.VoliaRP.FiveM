local handlers, mapCalls, radarLayouts, threads = {}, {}, {}, {}
local env = setmetatable({}, { __index = _G })
local screenWidth, screenHeight, safeZone = 1920, 1080, 0.9
local bigmapActive, bigmapFull, radarHidden, paused = false, false, false, false
local measurements, alignmentResets = 0, 0
local aligned = false

env.Volia = {}
env.AddEventHandler = function(name, handler) handlers[name] = handler end
env.CreateThread = function(callback) threads[#threads + 1] = callback end
env.GetCurrentResourceName = function() return 'volia-assets' end
env.SetBigmapActive = function(expanded, fullMap)
	mapCalls[#mapCalls + 1] = { expanded = expanded, fullMap = fullMap }
	bigmapActive, bigmapFull = expanded, fullMap
end
env.IsBigmapActive = function() return bigmapActive end
env.IsBigmapFull = function() return bigmapFull end
env.IsRadarHidden = function() return radarHidden end
env.IsPauseMenuActive = function() return paused end
env.SetUseIslandMap = function() end
env.GetActiveScreenResolution = function() return screenWidth, screenHeight end
env.GetSafeZoneSize = function() return safeZone end
env.SetScriptGfxAlign = function(horizontal, vertical)
	assert(horizontal == string.byte('L') and vertical == string.byte('B'))
	aligned = true
end
env.GetScriptGfxPosition = function(x, y)
	assert(aligned, 'Перед вимірюванням потрібно встановити вирівнювання')
	measurements = measurements + 1
	local inset = (1 - safeZone) / 2
	return inset + x * screenHeight / screenWidth, 1 - inset + y
end
env.ResetScriptGfxAlign = function()
	aligned = false
	alignmentResets = alignmentResets + 1
end
env.TriggerEvent = function(name, layout)
	if name == 'volia:map:radar-layout' then radarLayouts[#radarLayouts + 1] = layout end
end

assert(loadfile('txData/server/resources/volia-assets/client/core/map.lua', 't', env))()
local map = env.Volia.Map
assert(map.getDisplayMode() == 'normal')
for _, mode in ipairs({ 'expanded', 'full', 'normal' }) do
	assert(map.cycleDisplayMode() == mode)
	assert(radarLayouts[#radarLayouts].mode == mode)
end
assert(mapCalls[1].expanded and not mapCalls[1].fullMap)
assert(mapCalls[2].expanded and mapCalls[2].fullMap)
assert(not mapCalls[3].expanded)
handlers['volia:map:cycle-display-mode']()
assert(map.getDisplayMode() == 'expanded')

for _, screen in ipairs({ {800, 600}, {1280, 720}, {1280, 800}, {1920, 1080}, {2560, 1440}, {3840, 2160}, {3440, 1440} }) do
	screenWidth, screenHeight = screen[1], screen[2]
	for _, zone in ipairs({ 0.9, 0.95, 1 }) do
		safeZone = zone
		for _, mode in ipairs({ 'normal', 'expanded', 'full' }) do
			bigmapActive, bigmapFull = mode ~= 'normal', mode == 'full'
			local layout = assert(map.getRadarLayout())
			assert(layout.mode == mode and layout.visible)
			assert(layout.left >= 0 and layout.top >= 0 and layout.right <= 1 and layout.bottom <= 1)
			assert(layout.right > layout.left and layout.bottom > layout.top)
			assert(math.abs(layout.width - (layout.right - layout.left)) < 0.000001)
			assert(math.abs(layout.height - (layout.bottom - layout.top)) < 0.000001)
			assert(math.abs(layout.bottom - (1 - (1 - zone) / 2)) < 0.000001,
				'Низ прив’язаний до Safe Zone, а не до обрізаного краю текстури')
			local minimumWidth = mode == 'normal' and 0.258 or 0.396
			assert(layout.width * screenWidth >= minimumWidth * screenHeight - 0.001,
				'Видима ширина маски відповідає режиму радара')
			local before = measurements
			map.getRadarLayout()
			assert(measurements == before, 'Незмінна геометрія не вимірюється повторно')
		end
	end
end
assert(measurements == alignmentResets * 2 and not aligned)

screenWidth, screenHeight, safeZone = 1920, 1080, 0.9
bigmapActive, bigmapFull = 0, 0
assert(map.getDisplayMode() == 'normal')
bigmapActive = 1
assert(map.getDisplayMode() == 'expanded')
bigmapFull = 1
assert(map.getDisplayMode() == 'full')
radarHidden = 1
assert(not map.getRadarLayout().visible, 'Прихований радар приховує прив’язані компоненти')
radarHidden, paused = 0, 1
assert(not map.getRadarLayout().visible)
paused = 0
assert(map.getRadarLayout().visible)

handlers['volia:map:request-radar-layout']()
assert(radarLayouts[#radarLayouts].visible)
local count = #radarLayouts
handlers['volia:map:request-radar-layout']()
assert(#radarLayouts == count + 1, 'Повторне відкриття UI отримує геометрію з кешу')
local clipped = assert(map.calculateRadarLayout(-0.01, 0.3, 0.4, 1.02, 'full'))
assert(clipped.left == 0 and clipped.bottom == 1)
assert(map.calculateRadarLayout(0, 0, 0, 1, 'normal') == nil)
assert(map.calculateRadarLayout(-2, 0, -1, 1, 'normal') == nil)
assert(map.calculateRadarLayout(0/0, 0, 1, 1, 'normal') == nil)
env.Wait = function() coroutine.yield() end
local monitor = coroutine.create(threads[3])
count = #radarLayouts
assert(coroutine.resume(monitor))
assert(#radarLayouts == count, 'Незмінна геометрія не надсилається повторно до HUD')
radarHidden = true
assert(coroutine.resume(monitor))
assert(#radarLayouts == count + 1 and not radarLayouts[#radarLayouts].visible)
assert(coroutine.resume(monitor))
assert(#radarLayouts == count + 1, 'Прихований радар також не породжує повторних оновлень')
radarHidden = false
assert(coroutine.resume(monitor))
assert(#radarLayouts == count + 2 and radarLayouts[#radarLayouts].visible)
handlers.onClientResourceStop('volia-assets')
assert(coroutine.resume(monitor) and coroutine.status(monitor) == 'dead', 'Цикл вимірювання завершується разом із ресурсом')
assert(not mapCalls[#mapCalls].expanded and not mapCalls[#mapCalls].fullMap)
count = #radarLayouts
handlers['volia:map:request-radar-layout']()
assert(#radarLayouts == count, 'Після зупинки ресурсу події більше не публікуються')
print('Успішно: режими, 7 екранів, 3 Safe Zone, видимість, числові BOOL, кеш і життєвий цикл геометрії радара')
