Volia = Volia or {}

local Map = Volia.Map or {}
Volia.Map = Map

Map.Kind = {
	ISLAND = 'island',
	RADAR = 'radar',
}

Map.DisplayMode = {
	NORMAL = 'normal',
	EXPANDED = 'expanded',
	FULL = 'full',
}

local displayModes = {
	{ id = Map.DisplayMode.NORMAL, expanded = false, fullMap = false },
	{ id = Map.DisplayMode.EXPANDED, expanded = true, fullMap = false },
	{ id = Map.DisplayMode.FULL, expanded = true, fullMap = true },
}
-- Координати відповідають компонентам minimap та bigmap із frontend.xml GTA V.
-- GetScriptGfxPosition переводить ці якорі у фактичні координати поточного екрана.
local radarComponents = {
	[Map.DisplayMode.NORMAL] = {
		left = -0.0045,
		bottom = 0.002,
		visibleWidthInScreenHeights = 31 / 120,
		visibleTopInsetInScreenHeights = 1 / 150,
		height = 0.188888,
	},
	[Map.DisplayMode.EXPANDED] = {
		left = -0.003975,
		bottom = 0.022,
		visibleWidthInScreenHeights = 1 / 2.52,
		visibleTopInsetInScreenHeights = 0.0264,
		height = 0.460416666,
	},
}
-- Відступ видимої маски від технічного якоря, у частках висоти екрана.
-- Це модель стандартного радара: FiveM не повертає прямокутник видимих пікселів маски.
local radarMaskHorizontalInsetInScreenHeights = 1 / 120
local activeDisplayModeIndex = 1
local cachedRadarGeometry
local cachedRadarGeometryKey
local lastRadarLayoutSignature
local radarRefreshPending = true
local refreshingRadar = false


local profiles = {}
local profileOrder = {}
local activeProfile
local activeZoom = 0
local activeRadarOrigin
local running = true

local profileCheckIntervalMilliseconds = 500
local inactiveRadarWaitMilliseconds = 250
local radarLayoutCheckIntervalMilliseconds = 100

local function getActiveDisplayMode()
	-- A one-frame native refresh must not become the user's selected Z mode.
	if refreshingRadar then return displayModes[activeDisplayModeIndex].id end
	if type(IsBigmapActive) ~= 'function' then
		return displayModes[activeDisplayModeIndex].id
	end

	local bigmapActive = IsBigmapActive()
	if bigmapActive ~= true and bigmapActive ~= 1 then
		return Map.DisplayMode.NORMAL
	end

	if type(IsBigmapFull) == 'function' then
		local bigmapFull = IsBigmapFull()
		if bigmapFull == true or bigmapFull == 1 then
			return Map.DisplayMode.FULL
		end
	end

	return Map.DisplayMode.EXPANDED
end

local function getDisplayModeIndex(mode)
	for index, displayMode in ipairs(displayModes) do
		if displayMode.id == mode then
			return index
		end
	end

	return 1
end

function Map.calculateRadarLayout(left, top, right, bottom, mode)
	local function isFinite(value)
		return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
	end
	if not isFinite(left) or not isFinite(top) or not isFinite(right) or not isFinite(bottom)
		or right <= left or bottom <= top then
		return nil
	end

	-- Компонент GTA може виходити за екран; HUD прив'язується до його видимої частини.
	left = math.max(0, left)
	top = math.max(0, top)
	right = math.min(1, right)
	bottom = math.min(1, bottom)
	if right <= left or bottom <= top then
		return nil
	end

	local displayMode = mode == Map.DisplayMode.FULL and Map.DisplayMode.FULL
		or mode == Map.DisplayMode.EXPANDED and Map.DisplayMode.EXPANDED
		or Map.DisplayMode.NORMAL

	return {
		left = left,
		top = top,
		right = right,
		bottom = bottom,
		width = right - left,
		height = bottom - top,
		mode = displayMode,
	}
end

local function nativeBoolean(value)
	return value == true or value == 1
end

local function isRadarVisible()
	return not (type(IsRadarHidden) == 'function' and nativeBoolean(IsRadarHidden()))
		and not (type(IsPauseMenuActive) == 'function' and nativeBoolean(IsPauseMenuActive()))
end

function Map.getRadarLayout()
	if type(SetScriptGfxAlign) ~= 'function'
		or type(GetActiveScreenResolution) ~= 'function'
		or type(GetScriptGfxPosition) ~= 'function'
		or type(ResetScriptGfxAlign) ~= 'function' then
		return nil
	end

	local mode = getActiveDisplayMode()
	local component = mode == Map.DisplayMode.NORMAL
		and radarComponents[Map.DisplayMode.NORMAL]
		or radarComponents[Map.DisplayMode.EXPANDED]
	local alignLeft = string.byte('L')
	local alignBottom = string.byte('B')
	local screenWidth, screenHeight = GetActiveScreenResolution()
	if type(screenWidth) ~= 'number' or type(screenHeight) ~= 'number'
		or screenWidth <= 0 or screenHeight <= 0 then
		return nil
	end

	local safeZone = type(GetSafeZoneSize) == 'function' and GetSafeZoneSize() or 1
	local key = ('%s:%s:%s:%s'):format(screenWidth, screenHeight, safeZone, mode)
	if key ~= cachedRadarGeometryKey then
		SetScriptGfxAlign(alignLeft, alignBottom)
		local left, top = GetScriptGfxPosition(component.left, component.bottom - component.height)
		-- Нульова вертикальна координата задає нижній якір HUD, а не край текстури за екраном.
		local _, bottom = GetScriptGfxPosition(component.left, 0)
		ResetScriptGfxAlign()
		left = left + radarMaskHorizontalInsetInScreenHeights * screenHeight / screenWidth
		top = top + component.visibleTopInsetInScreenHeights
		local right = left + component.visibleWidthInScreenHeights * screenHeight / screenWidth
		cachedRadarGeometry = Map.calculateRadarLayout(left, top, right, bottom, mode)
		cachedRadarGeometryKey = cachedRadarGeometry ~= nil and key or nil
	end

	if cachedRadarGeometry == nil then return nil end
	local layout = {}
	for name, value in pairs(cachedRadarGeometry) do layout[name] = value end
	layout.visible = isRadarVisible()
	layout.safeZone = safeZone
	return layout
end

local function publishRadarLayout(force)
	if not running then return end
	local layout = Map.getRadarLayout()
	if layout == nil then return end
	local signature = ('%.6f:%.6f:%.6f:%.6f:%s:%s:%.3f'):format(
		layout.left, layout.top, layout.right, layout.bottom, layout.mode, tostring(layout.visible), layout.safeZone)
	if force ~= true and signature == lastRadarLayoutSignature then return end
	lastRadarLayoutSignature = signature
	TriggerEvent('volia:map:radar-layout', layout)
end

AddEventHandler('volia:map:request-radar-layout', function() publishRadarLayout(true) end)

function Map.getDisplayMode()
	return getActiveDisplayMode()
end

function Map.cycleDisplayMode()
	if not running then return getActiveDisplayMode() end
	activeDisplayModeIndex = getDisplayModeIndex(getActiveDisplayMode()) % #displayModes + 1
	local mode = displayModes[activeDisplayModeIndex]
	SetBigmapActive(mode.expanded, mode.fullMap)
	publishRadarLayout()
	CreateThread(function()
		Wait(0)
		publishRadarLayout()
	end)
	return mode.id
end

AddEventHandler('volia:map:cycle-display-mode', function()
	Map.cycleDisplayMode()
end)

local function requestRadarRefresh()
	if running then radarRefreshPending = true end
end
AddEventHandler('playerSpawned', requestRadarRefresh)
AddEventHandler('volia:player:character:spawned', requestRadarRefresh)

local function refreshRadarPresentation()
	if not radarRefreshPending or refreshingRadar or not isRadarVisible() then return end
	activeDisplayModeIndex = getDisplayModeIndex(getActiveDisplayMode())
	radarRefreshPending = false
	refreshingRadar = true
	-- GTA can retain an uninitialised minimap after spawn/character preview even
	-- though IsRadarHidden is false. Rebuild it as Z does, then restore the mode.
	SetBigmapActive(not displayModes[activeDisplayModeIndex].expanded, false)
	CreateThread(function()
		Wait(0)
		if not running then return end
		local mode = displayModes[activeDisplayModeIndex]
		SetBigmapActive(mode.expanded, mode.fullMap)
		refreshingRadar = false
		publishRadarLayout(true)
	end)
end

local function finiteNumber(value)
	local number = tonumber(value)
	if number and number == number and number ~= math.huge and number ~= -math.huge then return number end
end

local function normalizeRadius(value, fallback)
	local radius = finiteNumber(value)
	if radius == nil or radius <= 0 then
		return fallback
	end

	return radius
end

local function normalizePriority(value)
	local priority = finiteNumber(value)
	if priority == nil then
		return 0
	end

	return math.floor(priority)
end

local function prepareProfile(profile)
	if type(profile) ~= 'table'
		or type(profile.name) ~= 'string'
		or profile.name == ''
		or (profile.kind ~= Map.Kind.ISLAND and profile.kind ~= Map.Kind.RADAR)
		or type(profile.center) ~= 'vector3'
		or not finiteNumber(profile.center.x) or not finiteNumber(profile.center.y) or not finiteNumber(profile.center.z) then
		return nil
	end

	if profile.radarOrigin ~= nil and (type(profile.radarOrigin) ~= 'vector2'
		or not finiteNumber(profile.radarOrigin.x) or not finiteNumber(profile.radarOrigin.y)) then
		return nil
	end

	local preparedProfile = {
		name = profile.name,
		kind = profile.kind,
		center = profile.center,
		enterRadius = normalizeRadius(profile.enterRadius, 500.0),
		exitRadius = normalizeRadius(profile.exitRadius, nil),
		priority = normalizePriority(profile.priority),
		getZoom = profile.getZoom,
		getRadarOrigin = profile.getRadarOrigin,
		interior = profile.interior,
		radarOrigin = profile.radarOrigin or vec2(profile.center.x, profile.center.y),
		minHeight = finiteNumber(profile.minHeight),
		maxHeight = finiteNumber(profile.maxHeight),
		heading = math.floor(finiteNumber(profile.heading) or 0) % 360,
		zoom = math.floor(finiteNumber(profile.zoom) or 0),
	}

	if preparedProfile.minHeight ~= nil
		and preparedProfile.maxHeight ~= nil
		and preparedProfile.minHeight > preparedProfile.maxHeight then
		return nil
	end

	if preparedProfile.exitRadius == nil
		or preparedProfile.exitRadius < preparedProfile.enterRadius then
		preparedProfile.exitRadius = preparedProfile.enterRadius + 100.0
	end

	if preparedProfile.kind == Map.Kind.RADAR
		and type(preparedProfile.interior) ~= 'string' then
		return nil
	end

	if preparedProfile.getZoom ~= nil
		and type(preparedProfile.getZoom) ~= 'function' then
		return nil
	end

	if preparedProfile.getRadarOrigin ~= nil
		and type(preparedProfile.getRadarOrigin) ~= 'function' then
		return nil
	end

	preparedProfile.interiorHash = preparedProfile.interior ~= nil
		and GetHashKey(preparedProfile.interior)
		or nil

	return preparedProfile
end

---@param profile table
---@return boolean
function Map.register(profile)
	if not running then return false end
	local preparedProfile = prepareProfile(profile)
	if preparedProfile == nil then
		return false
	end

	if profiles[preparedProfile.name] == nil then
		profileOrder[#profileOrder + 1] = preparedProfile.name
	end

	profiles[preparedProfile.name] = preparedProfile
	return true
end

---@return string|nil
function Map.getActiveProfile()
	return activeProfile and activeProfile.name or nil
end

local function getPlayerCoords()
	local playerPed = PlayerPedId()
	if not DoesEntityExist(playerPed) then
		return nil, nil
	end

	return GetEntityCoords(playerPed), playerPed
end

local function getDistance(profile, playerCoords)
	return #(playerCoords - profile.center)
end

local function isWithinHeight(profile, playerCoords)
	if profile.minHeight ~= nil and playerCoords.z < profile.minHeight then
		return false
	end

	if profile.maxHeight ~= nil and playerCoords.z > profile.maxHeight then
		return false
	end

	return true
end

local function profileHasPriority(left, right, playerCoords)
	if right == nil then
		return true
	end

	if left.priority ~= right.priority then
		return left.priority > right.priority
	end

	-- За однакового пріоритету зберігаємо поточну схему до виходу з її радіуса.
	if left == activeProfile then
		return true
	end
	if right == activeProfile then
		return false
	end

	return getDistance(left, playerCoords) < getDistance(right, playerCoords)
end

local function resolveProfile(playerCoords)
	local resolvedProfile
	for _, profileName in ipairs(profileOrder) do
		local profile = profiles[profileName]
		local radius = profile == activeProfile and profile.exitRadius or profile.enterRadius
		if isWithinHeight(profile, playerCoords)
			and getDistance(profile, playerCoords) <= radius
			and profileHasPriority(profile, resolvedProfile, playerCoords) then
			resolvedProfile = profile
		end
	end

	return resolvedProfile
end

local function resolveZoom(profile, playerCoords, playerPed)
	if profile == nil or type(profile.getZoom) ~= 'function' then
		return profile and profile.zoom or 0
	end

	local success, zoom = pcall(profile.getZoom, playerCoords, playerPed)
	if not success then
		return profile.zoom
	end

	return math.floor(finiteNumber(zoom) or profile.zoom)
end

local function resolveRadarOrigin(profile, playerCoords, playerPed, zoom)
	if profile == nil or type(profile.getRadarOrigin) ~= 'function' then
		return profile and profile.radarOrigin or nil
	end

	local success, radarOrigin = pcall(profile.getRadarOrigin, playerCoords, playerPed, zoom)
	if not success or type(radarOrigin) ~= 'vector2'
		or not finiteNumber(radarOrigin.x) or not finiteNumber(radarOrigin.y) then
		return profile.radarOrigin
	end

	return radarOrigin
end

local function applyProfile(profile, zoom, radarOrigin)
	activeZoom = zoom
	activeRadarOrigin = radarOrigin
	if activeProfile == profile then
		return
	end

	activeProfile = profile
	SetUseIslandMap(profile ~= nil and profile.kind == Map.Kind.ISLAND)
end

local function refreshProfile()
	local playerCoords, playerPed = getPlayerCoords()
	if playerCoords == nil then
		applyProfile(nil, 0, nil)
		return
	end

	local profile = resolveProfile(playerCoords)
	local zoom = resolveZoom(profile, playerCoords, playerPed)
	applyProfile(profile, zoom, resolveRadarOrigin(profile, playerCoords, playerPed, zoom))
end

local function renderRadarProfile(profile)
	SetRadarAsExteriorThisFrame()
	SetRadarAsInteriorThisFrame(
		profile.interiorHash,
		activeRadarOrigin.x,
		activeRadarOrigin.y,
		profile.heading,
		activeZoom)
end

CreateThread(function()
	while running and not NetworkIsSessionStarted() do
		Wait(0)
	end

	if not running then
		return
	end

	refreshProfile()

	while running do
		Wait(profileCheckIntervalMilliseconds)
		if running then refreshProfile() end
	end
end)

CreateThread(function()
	while running do
		local profile = activeProfile
		if profile ~= nil and profile.kind == Map.Kind.RADAR and isRadarVisible() then
			renderRadarProfile(profile)
			Wait(0)
		else
			Wait(inactiveRadarWaitMilliseconds)
		end
	end
end)

CreateThread(function()
	while running do
		refreshRadarPresentation()
		publishRadarLayout()
		Wait(radarLayoutCheckIntervalMilliseconds)
	end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	running = false
	radarRefreshPending = false
	refreshingRadar = false
	activeProfile = nil
	activeZoom = 0
	SetBigmapActive(false, false)
	SetUseIslandMap(false)
end)
