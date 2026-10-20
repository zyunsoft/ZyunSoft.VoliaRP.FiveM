Volia = Volia or {}
Volia.UI = Volia.UI or {}

local Dimension = Volia.Player.Dimension
local PlayerState = Volia.Player.State
local timeStateKey = Volia.World.Time.StateKey
local weatherStateKey = Volia.World.Weather.StateKey
local onlineCountStateKey = Volia.World.OnlineCount.StateKey
local characterSpawned = false
local lastPayload
local demoAirAlertStatuses = { 'YELLOW', 'RED', 'NONE' }
local demoAirAlertIntervalMs = 5000

local weatherLabels = {
	CLEAR = 'Ясно',
	EXTRASUNNY = 'Сонячно',
	CLOUDS = 'Хмарно',
	OVERCAST = 'Похмуро',
	RAIN = 'Дощ',
	THUNDER = 'Гроза',
	SMOG = 'Смог',
	FOGGY = 'Туман',
	SNOW = 'Сніг',
	SNOWLIGHT = 'Легкий сніг',
	BLIZZARD = 'Заметіль',
	XMAS = 'Сніг',
	HALLOWEEN = 'Туман',
	RAIN_HALLOWEEN = 'Дощ',
	SNOW_HALLOWEEN = 'Сніг',
}

local weatherIcons = {
	CLEAR = 'lucide:sun',
	EXTRASUNNY = 'lucide:sun',
	CLOUDS = 'lucide:cloud',
	OVERCAST = 'lucide:cloud',
	RAIN = 'lucide:cloud-rain',
	THUNDER = 'lucide:cloud-lightning',
	SMOG = 'lucide:cloud-fog',
	FOGGY = 'lucide:cloud-fog',
	SNOW = 'lucide:snowflake',
	SNOWLIGHT = 'lucide:cloud-snow',
	BLIZZARD = 'lucide:cloud-snow',
	XMAS = 'lucide:snowflake',
	HALLOWEEN = 'lucide:cloud-fog',
	RAIN_HALLOWEEN = 'lucide:cloud-rain',
	SNOW_HALLOWEEN = 'lucide:cloud-snow',
}

local alertPresentations = {
	RED = { title = 'РАКЕТНА', subtitle = 'НЕБЕЗПЕКА', icon = 'lucide:rocket' },
	YELLOW = { title = 'ЗАГРОЗА', subtitle = 'БПЛА', icon = 'lucide:radar' },
}

local weekdayLabels = { 'Нд', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб' }
local weekdayOffsets = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }

local function getWeekdayLabel(year, month, day)
	local adjustedYear = month < 3 and year - 1 or year
	local weekday = (adjustedYear
		+ math.floor(adjustedYear / 4)
		- math.floor(adjustedYear / 100)
		+ math.floor(adjustedYear / 400)
		+ weekdayOffsets[month]
		+ day) % 7
	return weekdayLabels[weekday + 1]
end

local function getLocalDimension()
	local playerServerId = GetPlayerServerId(PlayerId())
	if playerServerId <= 0 then return nil end
	return PlayerState.getPlayer(playerServerId, Dimension.StateKey)
end

local function getPresentationState()
	local worldTime = GlobalState[timeStateKey]
	local worldWeather = GlobalState[weatherStateKey]
	-- Тимчасова локальна демонстрація, доки сервіс не синхронізує тривогу.
	local demoAirAlertIndex = math.floor(GetGameTimer() / demoAirAlertIntervalMs) % #demoAirAlertStatuses + 1
	local airAlert = { enabled = true, status = demoAirAlertStatuses[demoAirAlertIndex] }
	local weatherType = type(worldWeather) == 'table' and worldWeather.weatherType or nil
	local weatherLabel = type(weatherType) == 'string' and weatherLabels[weatherType] or nil
	local date = nil

	if type(worldTime) == 'table'
		and type(worldTime.year) == 'number'
		and type(worldTime.month) == 'number'
		and type(worldTime.day) == 'number' then
		date = ('%s %02d.%02d.%04d'):format(
			getWeekdayLabel(worldTime.year, worldTime.month, worldTime.day),
			worldTime.day,
			worldTime.month,
			worldTime.year)
	end

	local alert = nil
	if type(airAlert) == 'table' and airAlert.enabled == true then
		local status = type(airAlert.status) == 'string' and airAlert.status:upper() or 'NONE'
		local presentation = alertPresentations[status]
		if presentation ~= nil then
			alert = {
				status = status,
				title = presentation.title,
				subtitle = presentation.subtitle,
				icon = presentation.icon,
			}
		end
	end

	return {
		visible = characterSpawned and getLocalDimension() == Dimension.SharedBucket,
		date = date,
		time = ('%02d:%02d'):format(GetClockHours(), GetClockMinutes()),
		playerId = GetPlayerServerId(PlayerId()),
		onlineCount = GlobalState[onlineCountStateKey],
		weather = weatherLabel ~= nil and {
			label = weatherLabel,
			icon = weatherIcons[weatherType],
			temperature = type(worldWeather) == 'table'
				and type(worldWeather.temperatureCelsius) == 'number'
				and ('%.0f °C'):format(worldWeather.temperatureCelsius)
				or nil,
		} or nil,
		airAlert = alert,
	}
end

local function syncHud(force)
	local payload = getPresentationState()
	local encoded = json.encode(payload)
	if force ~= true and encoded == lastPayload then return end

	lastPayload = encoded
	SendNUIMessage({ type = 'ui:hud', payload = payload })
end

AddEventHandler('volia:ui:ready', function()
	syncHud(true)
end)

AddEventHandler('volia:player:character:loading', function()
	characterSpawned = false
	syncHud(true)
end)

AddEventHandler('volia:player:character:spawned', function()
	characterSpawned = true
	syncHud(true)
end)

PlayerState.onPlayerChange(Dimension.StateKey, function(playerServerId)
	if playerServerId ~= GetPlayerServerId(PlayerId()) then return end
	syncHud(true)
end)

AddStateBagChangeHandler(timeStateKey, 'global', function()
	syncHud(true)
end)

AddStateBagChangeHandler(weatherStateKey, 'global', function()
	syncHud(true)
end)

AddStateBagChangeHandler(onlineCountStateKey, 'global', function()
	syncHud(true)
end)

CreateThread(function()
	syncHud(true)
	while true do
		Wait(1000)
		syncHud(false)
	end
end)
