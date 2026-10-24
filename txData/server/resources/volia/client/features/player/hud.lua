Volia = Volia or {}
Volia.UI = Volia.UI or {}

local weatherStateKey = Volia.World.Weather.StateKey
local onlineCountStateKey = Volia.World.OnlineCount.StateKey
local airAlertDomain = Volia.World.AirAlert
local lastPayload
local voiceActive = false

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
local radarLayout
local address
local zone

local function getWeekdayLabel(year, month, day)
	local adjustedYear = month < 3 and year - 1 or year
	local weekday = (
		adjustedYear
		+ math.floor(adjustedYear / 4)
		- math.floor(adjustedYear / 100)
		+ math.floor(adjustedYear / 400)
		+ weekdayOffsets[month]
		+ day
	) % 7
	return weekdayLabels[weekday + 1]
end

local function getPresentationState()
	local worldTime = Volia.World.Time.getCurrentDateTime()
	local worldWeather = GlobalState[weatherStateKey]
	local selectedLocationName = airAlertDomain ~= nil
			and type(airAlertDomain.getSelectedLocationName) == 'function'
			and airAlertDomain.getSelectedLocationName()
		or nil
	local selectedAlertType = airAlertDomain ~= nil
			and type(airAlertDomain.getSelectedAlertType) == 'function'
			and airAlertDomain.getSelectedAlertType()
		or nil
	local weatherType = type(worldWeather) == 'table' and worldWeather.weatherType or nil
	local weatherLabel = type(weatherType) == 'string' and weatherLabels[weatherType] or nil
	local date = nil

	if worldTime ~= nil then
		date = ('%s %02d.%02d.%04d'):format(
			getWeekdayLabel(worldTime.year, worldTime.month, worldTime.day),
			worldTime.day,
			worldTime.month,
			worldTime.year
		)
	end

	local alert = nil
	local status = type(selectedAlertType) == 'string' and selectedAlertType:upper() or nil
	local presentation = status ~= nil and alertPresentations[status] or nil
	if type(selectedLocationName) == 'string' and presentation ~= nil then
		alert = {
			status = status,
			title = presentation.title,
			subtitle = presentation.subtitle,
			icon = presentation.icon,
		}
	end

	return {
		visible = true,
		date = date,
		time = worldTime ~= nil and ('%02d:%02d'):format(worldTime.hour, worldTime.minute)
			or ('%02d:%02d'):format(GetClockHours(), GetClockMinutes()),
		playerId = GetPlayerServerId(PlayerId()),
		onlineCount = GlobalState[onlineCountStateKey],
		weather = weatherLabel ~= nil and {
			label = weatherLabel,
			icon = weatherIcons[weatherType],
			temperature = type(worldWeather) == 'table' and type(worldWeather.temperatureCelsius) == 'number' and ('%.0f °C'):format(
				worldWeather.temperatureCelsius
			) or nil,
		} or nil,
		airAlert = alert,
		radarLayout = radarLayout,
		address = address,
		zone = zone,
		voiceActive = voiceActive,
	}
end

local function syncHud(force)
	local payload = getPresentationState()
	local encoded = json.encode(payload)
	if force ~= true and encoded == lastPayload then
		return
	end

	lastPayload = encoded
	Volia.UI.send({ type = 'ui:hud', payload = payload })
end

AddEventHandler('volia:ui:ready', function()
	TriggerEvent('volia:map:request-radar-layout')
	syncHud(true)
end)

AddEventHandler('volia:map:radar-layout', function(layout)
	if type(layout) ~= 'table' or type(layout.left) ~= 'number' or type(layout.top) ~= 'number'
		or type(layout.right) ~= 'number' or type(layout.bottom) ~= 'number'
		or type(layout.width) ~= 'number' or type(layout.height) ~= 'number'
		or (layout.mode ~= 'normal' and layout.mode ~= 'expanded' and layout.mode ~= 'full') then
		return
	end

	radarLayout = {
		left = layout.left,
		top = layout.top,
		right = layout.right,
		bottom = layout.bottom,
		width = layout.width,
		height = layout.height,
		mode = layout.mode,
		visible = layout.visible ~= false,
		safeZone = type(layout.safeZone) == 'number' and layout.safeZone or 1,
	}
	syncHud(true)
end)

AddEventHandler('volia:address:changed', function(value)
	address = value
	syncHud(false)
end)
AddEventHandler('volia:zones:local-changed', function(value)
	zone = value and { type=value.type, id=value.id } or {type='normal',id=''}
	syncHud(false)
end)

AddEventHandler('volia:air-alert:selected-status:changed', function()
	syncHud(true)
end)

AddEventHandler('volia:voice:status-changed', function(isVoiceActive)
	if type(isVoiceActive) ~= 'boolean' or isVoiceActive == voiceActive then
		return
	end

	voiceActive = isVoiceActive
	syncHud(false)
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
