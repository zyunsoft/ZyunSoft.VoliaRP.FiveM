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
local activeDisplayModeIndex = 1

local profiles = {}
local profileOrder = {}
local activeProfile
local activeZoom = 0
local activeRadarOrigin
local running = true

local profileCheckIntervalMilliseconds = 500
local inactiveRadarWaitMilliseconds = 250
local radarLayoutCheckIntervalMilliseconds = 500

function Map.calculateRadarLayout(screenWidth, screenHeight, safeZone, mode)
	local function isFinite(value)
		return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
	end
	if not isFinite(screenWidth) or not isFinite(screenHeight) or screenWidth <= 0 or screenHeight <= 0 then
		return nil
	end
	if not isFinite(safeZone) then
		return nil
	end

	local aspectRatio = screenWidth / screenHeight
	local inset = math.max(0, math.min((1 - safeZone) / 2, 0.05))
	local width = 1 / (4 * aspectRatio)
	local height = 1 / 5.674
	local left = inset
	local bottom = 1 - inset
	local top = bottom - height
	local right = left + width

	return {
		left = left,
		top = top,
		right = right,
		bottom = bottom,
		width = width,
		height = height,
		mode = (mode == Map.DisplayMode.NORMAL or mode == Map.DisplayMode.EXPANDED or mode == Map.DisplayMode.FULL)
				and mode
			or Map.DisplayMode.NORMAL,
	}
end

function Map.getRadarLayout()
	if type(GetActiveScreenResolution) ~= 'function' or type(GetSafeZoneSize) ~= 'function' then
		return nil
	end

	local screenWidth, screenHeight = GetActiveScreenResolution()
	return Map.calculateRadarLayout(screenWidth, screenHeight, GetSafeZoneSize(), Map.getDisplayMode())
end

local function publishRadarLayout()
	local layout = Map.getRadarLayout()
	if layout ~= nil and type(TriggerEvent) == 'function' then
		TriggerEvent('volia:map:radar-layout', layout)
	end
end

AddEventHandler('volia:map:request-radar-layout', publishRadarLayout)

function Map.getDisplayMode()
	return displayModes[activeDisplayModeIndex].id
end

function Map.cycleDisplayMode()
	activeDisplayModeIndex = activeDisplayModeIndex % #displayModes + 1
	local mode = displayModes[activeDisplayModeIndex]
	SetBigmapActive(mode.expanded, mode.fullMap)
	publishRadarLayout()
	return mode.id
end

AddEventHandler('volia:map:cycle-display-mode', function()
	Map.cycleDisplayMode()
end)

local function normalizeRadius(value, fallback)
	local radius = tonumber(value)
	if radius == nil or radius <= 0 then
		return fallback
	end

	return radius
end

local function normalizePriority(value)
	local priority = tonumber(value)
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
		or type(profile.center) ~= 'vector3' then
		return nil
	end

	if profile.radarOrigin ~= nil and type(profile.radarOrigin) ~= 'vector2' then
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
		minHeight = tonumber(profile.minHeight),
		maxHeight = tonumber(profile.maxHeight),
		heading = math.floor(tonumber(profile.heading) or 0) % 360,
		zoom = math.floor(tonumber(profile.zoom) or 0),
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

	return math.floor(tonumber(zoom) or profile.zoom)
end

local function resolveRadarOrigin(profile, playerCoords, playerPed, zoom)
	if profile == nil or type(profile.getRadarOrigin) ~= 'function' then
		return profile and profile.radarOrigin or nil
	end

	local success, radarOrigin = pcall(profile.getRadarOrigin, playerCoords, playerPed, zoom)
	if not success or type(radarOrigin) ~= 'vector2' then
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
		refreshProfile()
	end
end)

CreateThread(function()
	while running do
		local profile = activeProfile
		if profile ~= nil and profile.kind == Map.Kind.RADAR then
			renderRadarProfile(profile)
			Wait(0)
		else
			Wait(inactiveRadarWaitMilliseconds)
		end
	end
end)

CreateThread(function()
	local lastLayout
	while running do
		local layout = Map.getRadarLayout()
		if layout ~= nil then
			local signature = ('%.5f:%.5f:%.5f:%.5f:%s'):format(
				layout.left,
				layout.top,
				layout.right,
				layout.bottom,
				layout.mode
			)
			if signature ~= lastLayout then
				lastLayout = signature
				TriggerEvent('volia:map:radar-layout', layout)
			end
		end
		Wait(radarLayoutCheckIntervalMilliseconds)
	end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	running = false
	activeProfile = nil
	activeZoom = 0
	SetBigmapActive(false, false)
	SetUseIslandMap(false)
end)
