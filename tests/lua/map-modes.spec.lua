local handlers = {}
local mapCalls = {}
local radarLayouts = {}
local env = setmetatable({}, { __index = _G })
local screenWidth, screenHeight = 1920, 1080

env.Volia = {}
env.AddEventHandler = function(name, handler)
	handlers[name] = handler
end
env.CreateThread = function() end
env.GetCurrentResourceName = function()
	return 'volia-assets'
end
env.SetBigmapActive = function(expanded, fullMap)
	mapCalls[#mapCalls + 1] = { expanded = expanded, fullMap = fullMap }
end
env.SetUseIslandMap = function() end
env.GetActiveScreenResolution = function()
	return screenWidth, screenHeight
end
env.GetSafeZoneSize = function()
	return 0.9
end
env.TriggerEvent = function(name, layout)
	if name == 'volia:map:radar-layout' then
		radarLayouts[#radarLayouts + 1] = layout
	end
end

assert(loadfile('txData/server/resources/volia-assets/client/core/map.lua', 't', env))()

local map = env.Volia.Map
assert(map.getDisplayMode() == map.DisplayMode.NORMAL)
assert(map.cycleDisplayMode() == map.DisplayMode.EXPANDED)
assert(mapCalls[1].expanded and not mapCalls[1].fullMap)
assert(map.cycleDisplayMode() == map.DisplayMode.FULL)
assert(mapCalls[2].expanded and mapCalls[2].fullMap)
assert(map.cycleDisplayMode() == map.DisplayMode.NORMAL)
assert(not mapCalls[3].expanded and not mapCalls[3].fullMap)

handlers['volia:map:cycle-display-mode']()
assert(map.getDisplayMode() == map.DisplayMode.EXPANDED, 'Подія клавіші перемикає централізований режим мапи')
assert(radarLayouts[#radarLayouts].mode == map.DisplayMode.EXPANDED, 'HUD отримує активний режим мапи')

local normalLayout = map.calculateRadarLayout(1920, 1080, 0.9, map.DisplayMode.NORMAL)
local wideLayout = map.calculateRadarLayout(2560, 1080, 0.9, map.DisplayMode.NORMAL)
local classicLayout = map.calculateRadarLayout(1280, 960, 0.9, map.DisplayMode.NORMAL)
assert(math.abs(normalLayout.left - 0.05) < 0.0001 and math.abs(normalLayout.bottom - 0.95) < 0.0001)
assert(wideLayout.width < normalLayout.width, 'Ширина радара змінюється відповідно до співвідношення сторін')
assert(classicLayout.width > normalLayout.width, 'Широкий радар у форматі 4:3 має відповідну межу')
assert(map.calculateRadarLayout(0, 1080, 0.9, map.DisplayMode.NORMAL) == nil, 'Некоректна роздільна здатність відхиляється')

print('PASS: перемикання режимів мапи та адаптивні межі радара')

handlers.onClientResourceStop('volia-assets')
assert(not mapCalls[#mapCalls].expanded and not mapCalls[#mapCalls].fullMap, 'Зупинка ресурсу скидає розгорнуту мапу')
