local ServiceClient = Volia.ServiceClient
local PlayerConnection = ServiceClient.Server.PlayerConnection
local userSettings = Volia.Player.Settings
local validators = {}

function userSettings.register(name, validate)
	assert(type(name) == 'string' and type(validate) == 'function' and validators[name] == nil, 'Invalid setting registration')
	validators[name] = validate
end

local function validateBoolean(value)
	return value, type(value) == 'boolean'
end

userSettings.register('hudPanelBackgroundEnabled', validateBoolean)
userSettings.register('hudReferencePanel', Volia.Player.HudPanel.validate)
userSettings.register('speedometerStyle', function(value)
	return value, value == 'dial' or value == 'rectangular'
end)
userSettings.register('compassEnabled', validateBoolean)
userSettings.register('compassAddressEnabled', validateBoolean)
userSettings.register('chatAutoCloseAfterSend', validateBoolean)
userSettings.register('chatServerRoleplayEnabled', validateBoolean)
userSettings.register('chatTransientEnabled', validateBoolean)
userSettings.register('chatTransientDurationSeconds', function(value)
	return value, type(value) == 'number' and value % 1 == 0 and value >= 3 and value <= 60
end)
userSettings.register('contextMenuFavorites', function(value)
	if type(value) ~= 'table' or #value > 128 then return nil, false end
	local ids, seen = setmetatable({}, { __jsontype = 'array' }), {}
	for key, id in pairs(value) do
		if type(key) ~= 'number' or key % 1 ~= 0 or key < 1 or key > #value
			or type(id) ~= 'string' or #id < 1 or #id > 96 or not id:match('^[%w_.:%-]+$') then return nil, false end
	end
	for _, id in ipairs(value) do
		if not seen[id] then ids[#ids + 1] = id; seen[id] = true end
	end
	return ids, true
end)


-- Only explicitly client-editable settings may cross the client boundary. Sensitive
-- account settings remain server-side even when returned by the persistence service.
function userSettings.clientSnapshot(settings)
	local snapshot = type(json.object) == 'function' and json.object() or {}
	if type(settings) ~= 'table' then return snapshot end
	for name in pairs(validators) do
		if settings[name] ~= nil then snapshot[name] = settings[name] end
	end
	return snapshot
end

local function publish(playerSource)
	local connection = PlayerConnection.get(playerSource)
	if connection ~= nil then
		TriggerClientEvent(userSettings.SnapshotEvent, playerSource, userSettings.clientSnapshot(connection.settings))
	end
end
AddEventHandler(PlayerConnection.UpdatedEvent, publish)
RegisterNetEvent(userSettings.RequestEvent, function()
	if not PlayerConnection.get(source) or not Volia.Cooldowns.take('settings:snapshot', 3, 1, source) then return end
	publish(source)
end)

-- Both public preferences and private security state belong to the account.
local function applyAccountSetting(userId, name, value)
	for _, player in ipairs(GetPlayers()) do
		local connection = PlayerConnection.get(player)
		if connection and connection.userId == userId and type(connection.settings) == 'table' then
			connection.settings[name] = value
			publish(player)
		end
	end
end

local function update(playerSource, request, done)
	local settingName = request.settingName
	local function finish(ok, settings, errorMessage)
		done({ ok = ok, settings = settings and userSettings.clientSnapshot(settings) or nil, error = errorMessage })
	end
	local requestedValue = request.value
	if request.valueIsNull == true then
		requestedValue = json.null
	elseif request.valueIsNull ~= nil and type(request.valueIsNull) ~= 'boolean' then
		finish(false,
			nil,
			'Некоректне значення параметра налаштування.'
		)
		return
	end

	local connection = PlayerConnection.get(playerSource)
	if connection == nil or type(connection.userId) ~= 'string' or type(connection.settings) ~= 'table' then
		finish(false,
			nil,
			'Не вдалося визначити налаштування користувача.'
		)
		return
	end

	local validateValue = validators[settingName]
	if validateValue == nil then
		finish(false, nil, 'Невідомий параметр налаштування.')
		return
	end

	local value, valid = validateValue(requestedValue)
	if not valid then
		finish(false,
			nil,
			'Некоректне значення налаштування.'
		)
		return
	end

	local currentValue = connection.settings[settingName]
	if currentValue == json.null then
		currentValue = nil
	end
	if userSettings.valuesEqual(currentValue, value) then
		finish(true, connection.settings)
		return
	end

	ServiceClient.Core.Client.execute({
		scope = 'user',
		source = playerSource,
		userId = connection.userId,
		operation = 'server.users.settings.update',
		awaitOutcome = true,
		path = '/api/fivem/users/' .. connection.userId .. '/settings/' .. settingName,
		method = 'PUT',
		body = {
			value = value == nil and json.null or value,
		},
	}, function(settings, error)
		if error ~= nil or type(settings) ~= 'table' or not userSettings.valuesEqual(settings[settingName], value) then
			local description = error ~= nil and ServiceClient.Core.Errors.describe(error)
				or 'сервіс повернув некоректні налаштування'
			Volia.Logger.warn(
				('Не вдалося зберегти параметр налаштувань %s для гравця %s: %s'):format(
					tostring(settingName),
					tostring(playerSource),
					description
				)
			)
			finish(false,
				nil,
				'Не вдалося зберегти налаштування. Спробуйте ще раз.'
			)
			return
		end

		applyAccountSetting(connection.userId, settingName, settings[settingName])
		if GetPlayerName(playerSource) == nil or PlayerConnection.get(playerSource) ~= connection then
			return done({ ok = false, error = 'Сесія налаштувань змінилася.' })
		end
		finish(true, connection.settings)
	end)
end

-- Private security state uses the existing settings persistence but is never
-- registered as a client-writable/public setting.
function userSettings.writeTwoFactor(playerSource, userId, value, expected, callback)
	ServiceClient.Core.Client.execute({
		scope = 'user', source = playerSource, userId = userId,
		operation = 'server.users.settings.update', awaitOutcome = true,
		path = '/api/fivem/users/' .. userId .. '/settings/twoFactor', method = 'PUT',
		body = { value = value == nil and json.null or value, expectedValue = expected == nil and json.null or expected },
	}, function(settings, error)
		local actual = type(settings) == 'table' and settings.twoFactor or nil
		if error ~= nil or type(settings) ~= 'table' or not userSettings.valuesEqual(actual, value) then return callback(false) end
		applyAccountSetting(userId, 'twoFactor', actual)
		callback(true)
	end)
end

function userSettings.saveTwoFactor(playerSource, connection, value, callback)
	if PlayerConnection.get(playerSource) ~= connection or type(connection.userId) ~= 'string' then
		return callback(false)
	end
	userSettings.writeTwoFactor(playerSource, connection.userId, value, connection.settings.twoFactor, callback)
end

Volia.UI.Requests.register('user-setting-update', update)

