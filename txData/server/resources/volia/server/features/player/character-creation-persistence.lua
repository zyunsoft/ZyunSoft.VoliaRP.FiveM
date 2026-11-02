local VisualState = Volia.Player.CharacterVisualState
Volia = Volia or {}
Volia.Player = Volia.Player or {}
local Persistence = {}
Volia.Player.CharacterCreationPersistence = Persistence
local entries = {}
local overlayPrefixes = {
	'Beard',
	'Eyebrows',
	'Makeup',
	'Blush',
	'Lipstick',
	'ChestHair',
	'SkinAgeing',
	'SkinBlemish',
	'SkinBodyBlemish',
	'SkinAddBodyBlemishes',
	'SkinComplexion',
	'SkinSunDamage',
	'SkinMole',
}

local function appearanceBody(entry, gender, values)
	local preview = Volia.Player.CharacterAppearance.createPreview(entry.character, values, gender)
	local result = {}
	for _, field in ipairs(VisualState.getCharacterAppearanceFields()) do
		result[field] = preview[field]
	end
	result.appearanceTattooCodes = preview.appearanceTattooCodes
	for _, suffix in ipairs(overlayPrefixes) do
		local prefix = 'appearance' .. suffix
		if result[prefix .. 'Code'] == 'native:255' or result[prefix .. 'Code'] == nil then
			for field in pairs(result) do
				if field:sub(1, #prefix) == prefix then
					result[field] = nil
				end
			end
		elseif result[prefix .. 'ColorCode'] ~= nil then
			result[prefix .. 'SecondaryColorCode'] = result[prefix .. 'SecondaryColorCode'] or result[prefix .. 'ColorCode']
		end
	end
	return { gender = gender, appearance = result }
end

function Persistence.new(playerSource, userId, character)
	local key = userId .. ':' .. character.id
	local entry = entries[key] or { userId = userId, jobs = {}, busy = false, dirty = false, key = key }
	entry.source = playerSource
	entry.character = character
	entry.connected = true
	entries[key] = entry
	return entry
end

local function canRetry(error)
	if error.code == 'configuration_error' or error.code == 'serialization_error' then
		return false
	end
	return error.status == nil or error.status == 408 or error.status == 429 or error.status >= 500
end

local drain
local function nextRetry(entry)
	entry.retryDelay = math.min(entry.retryDelay and entry.retryDelay * 2 or 2000, 60000)
	return entry.retryDelay
end
local function enqueue(entry, action, body, callback)
	entry.jobs[#entry.jobs + 1] = { action = action, body = body, callback = callback }
	drain(entry)
end

drain = function(entry)
	if entry.busy then
		return
	end
	if #entry.jobs == 0 then
		if not entry.connected and not entry.dirty then
			entries[entry.key] = nil
		end
		return
	end
	local job = table.remove(entry.jobs, 1)
	if job.action == 'wait' then
		job.callback(entry.lastError)
		drain(entry)
		return
	end
	entry.busy = true
	Volia.ServiceClient.Core.Client.execute({
		scope = 'user',
		source = entry.source,
		userId = entry.userId,
		operation = 'player.character.creation.' .. job.action,
		awaitOutcome = true,
		path = '/api/fivem/users/' .. entry.userId .. '/characters/' .. entry.character.id .. '/creation/' .. job.action,
		method = job.action == 'complete' and 'POST' or 'PUT',
		body = job.body,
	}, function(response, error)
		entry.busy = false
		if error == nil and (type(response) ~= 'table' or response.id ~= entry.character.id) then
			error = { message = 'Сервіс повернув некоректну відповідь збереження персонажа.' }
		end
		if error ~= nil and job.action == 'complete' and canRetry(error) then
			-- An uncertain HTTP outcome is not a failed creation. Retry the same
			-- command; the service reloads under a row lock before granting items.
			entry.busy = true
			SetTimeout(nextRetry(entry), function()
				entry.busy = false
				table.insert(entry.jobs, 1, job)
				drain(entry)
			end)
			return
		end

		if error == nil then
			entry.retryDelay, entry.lastFailure = nil, nil
			-- Видалені необов’язкові шари відсутні в JSON; їхні кешовані значення також потрібно очистити.
			for _, field in ipairs(VisualState.getCharacterAppearanceFields()) do
				entry.character[field] = response[field]
			end
			for field, value in pairs(response) do
				entry.character[field] = value
			end
			Volia.ServiceClient.Server.PlayerConnection.updateCharacter(entry.userId, entry.character, VisualState.getCharacterAppearanceFields())
		else
			local failure = tostring(error.message)
			if entry.lastFailure ~= failure then
				Volia.Logger.error(('Не вдалося зберегти персонажа %s: %s'):format(entry.character.id, failure))
				entry.lastFailure = failure
			end
			local retryable = job.action == 'complete' or canRetry(error)
			if not retryable then
				entry.retry = false
				entry.retryGeneration = (entry.retryGeneration or 0) + 1
			end
			if (job.action == 'appearance' or job.action == 'complete') and (#entry.jobs == 0 or entry.jobs[1].action == 'wait') then
				entry.dirty = true
				entry.pending = entry.pending or { gender = job.body.gender, appearance = job.body.appearance }
				if not entry.retry and retryable then
					entry.retry = true
					entry.retryGeneration = (entry.retryGeneration or 0) + 1
					local retryGeneration = entry.retryGeneration
					SetTimeout(nextRetry(entry), function()
						if entry.retryGeneration ~= retryGeneration then
							return
						end
						entry.retry = false
						Persistence.flush(entry)
					end)
				end
			end
		end
		entry.lastError = error
		if job.callback ~= nil then
			job.callback(error)
		end
		drain(entry)
	end)
end

function Persistence.save(entry, gender, values)
	entry.pending = appearanceBody(entry, gender, values)
	entry.dirty = true
	if entry.scheduled then
		return
	end
	entry.scheduled = true
	entry.scheduleId = (entry.scheduleId or 0) + 1
	local scheduleId = entry.scheduleId
	SetTimeout(500, function()
		if entry.scheduleId ~= scheduleId then
			return
		end
		entry.scheduled = false
		Persistence.flush(entry)
	end)
end

function Persistence.flush(entry, callback)
	entry.scheduleId = (entry.scheduleId or 0) + 1
	entry.scheduled = false
	if entry.dirty and entry.pending ~= nil then
		local pending = entry.pending
		entry.dirty = false
		entry.pending = nil
		-- Об’єднуємо автозбереження під час HTTP-запиту, зберігаючи явні завдання переходів.
		local last = entry.jobs[#entry.jobs]
		if last ~= nil and last.action == 'appearance' and last.callback == nil then
			last.body = pending
			last.callback = callback
		else
			enqueue(entry, 'appearance', pending, callback)
		end
	elseif callback ~= nil then
		if not entry.busy and #entry.jobs == 0 then
			callback(nil)
		else
			enqueue(entry, 'wait', nil, callback)
		end
	end
end

function Persistence.changeGender(entry, gender, callback)
	Persistence.flush(entry)
	enqueue(entry, 'gender', { gender = gender }, callback)
end

function Persistence.complete(entry, gender, values, firstName, lastName, dateOfBirth, callback, starterOutfitCode, operationId)
	entry.dirty = false
	entry.pending = nil
	for index = #entry.jobs, 1, -1 do
		local job = entry.jobs[index]
		if job.action == 'appearance' and job.callback == nil then
			table.remove(entry.jobs, index)
		end
	end
	local body = appearanceBody(entry, gender, values)
	body.firstName = firstName
	body.lastName = lastName
	body.dateOfBirth = dateOfBirth
	body.starterOutfitCode = starterOutfitCode
	body.operationId = operationId
	enqueue(entry, 'complete', body, callback)
end

function Persistence.close(entry)
	entry.connected = false
	Persistence.flush(entry)
	drain(entry)
end
