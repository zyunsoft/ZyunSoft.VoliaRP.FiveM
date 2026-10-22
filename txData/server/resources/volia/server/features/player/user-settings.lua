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
userSettings.register('chatAutoCloseAfterSend', validateBoolean)

local function publish(playerSource)
	local connection = PlayerConnection.get(playerSource)
	if connection ~= nil then
		TriggerClientEvent(userSettings.SnapshotEvent, playerSource, connection.settings)
	end
end
AddEventHandler(PlayerConnection.UpdatedEvent, publish)
RegisterNetEvent(userSettings.RequestEvent, function()
	publish(source)
end)

local function update(playerSource, request, done)
	local settingName = request.settingName
	local function finish(ok, settings, errorMessage)
		done({ ok = ok, settings = settings, error = errorMessage })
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
		if GetPlayerName(playerSource) == nil or PlayerConnection.get(playerSource) ~= connection then
			return done({ ok = false, error = 'Сесія налаштувань змінилася.' })
		end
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

		connection.settings[settingName] = settings[settingName]
		publish(playerSource)
		finish(true, connection.settings)
	end)
end

Volia.UI.Requests.register('user-setting-update', update)

