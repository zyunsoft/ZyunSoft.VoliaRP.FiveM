Volia = Volia or {}
Volia.Admin = Volia.Admin or {}

local State = Volia.Player.State
local Connection = Volia.ServiceClient.Server.PlayerConnection
local Dimension = Volia.Player.Dimension
local sessions = {}
local sequence = 0
local Studio = Volia.Admin.PhotoStudio
local batchOwners = {}
local function releaseBatches(session)
 for id in pairs(session.batchInitialized) do if batchOwners[id]==session then batchOwners[id]=nil end end
end
local base64Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local base64Values = {}
for index = 1, #base64Alphabet do
	base64Values[base64Alphabet:sub(index, index)] = index - 1
end

local function decodeImage(dataUrl)
	if type(dataUrl) ~= 'string' or #dataUrl > 4 * 1024 * 1024 then
		return nil
	end
	local encoded = dataUrl:match('^data:image/webp;base64,([A-Za-z0-9+/=]+)$')
	if encoded == nil or #encoded % 4 ~= 0 then
		return nil
	end
	local padding = encoded:sub(-2) == '==' and 2 or encoded:sub(-1) == '=' and 1 or 0
	local decodedLength = (#encoded // 4) * 3 - padding
	if decodedLength < 64 or decodedLength > 1536 * 1024 then
		return nil
	end
	local chunks, bytes = {}, {}
	local byteCount = 0
	local function appendByte(byte)
		byteCount = byteCount + 1
		bytes[byteCount] = byte
		if byteCount == 256 then
			chunks[#chunks + 1] = string.char(table.unpack(bytes, 1, byteCount))
			bytes = {}
			byteCount = 0
		end
	end
	for index = 1, #encoded, 4 do
		local a, b = encoded:sub(index, index), encoded:sub(index + 1, index + 1)
		local c, d = encoded:sub(index + 2, index + 2), encoded:sub(index + 3, index + 3)
		local av, bv = base64Values[a], base64Values[b]
		local cv, dv = c == '=' and 0 or base64Values[c], d == '=' and 0 or base64Values[d]
		local lastGroup = index + 3 == #encoded
		if av == nil or bv == nil or cv == nil or dv == nil or (c == '=' and d ~= '=') or ((c == '=' or d == '=') and not lastGroup) then
			return nil
		end
		local value = (av << 18) | (bv << 12) | (cv << 6) | dv
		appendByte((value >> 16) & 255)
		if c ~= '=' then
			appendByte((value >> 8) & 255)
		end
		if d ~= '=' then
			appendByte(value & 255)
		end
	end
	if byteCount > 0 then
		chunks[#chunks + 1] = string.char(table.unpack(bytes, 1, byteCount))
	end
	local image = table.concat(chunks)
	if #image < 64 or #image > 1536 * 1024 or image:sub(1, 4) ~= 'RIFF' or image:sub(9, 12) ~= 'WEBP' then
		return nil
	end
	return image
end

local function allowed(playerSource)
	return playerSource > 0 and Volia.Admin.Operator.allowed(playerSource)
end

local function replyError(playerSource, message)
	Volia.Admin.Operator.notice(playerSource, message)
end

local function returnToCharacter(playerSource, session, expectedScreenId)
	return Volia.Player.CharacterSelection.resume(playerSource, session.characterId, expectedScreenId)
end

Volia.Admin.Operator.register('photo-studio', function(playerSource)
	if not allowed(playerSource) then
		return
	end
	if sessions[playerSource] ~= nil then
		Volia.Admin.Operator.notice(playerSource, 'Фотостудія вже відкрита.')
		return
	end
	local connection = Connection.get(playerSource)
	local characterId = State.getSelectedCharacterId(playerSource)
	local screen = Volia.UI.Screens.get(playerSource)
	local isGameplayScreen = screen == nil or (type(screen) == 'table' and screen.id == 'game')
	local character
	for _, item in ipairs(connection and connection.characters or {}) do
		if item.id == characterId and tonumber(item.status) == 2 then
			character = item
			break
		end
	end
	if character == nil or GetPlayerRoutingBucket(playerSource) ~= 0 or not isGameplayScreen then
		replyError(playerSource, 'Спочатку увійдіть у гру готовим персонажем.')
		return
	end
	local savedPosition = Volia.Player.CharacterStatePersistence.suspend(playerSource)
	if savedPosition == nil then
		replyError(playerSource, 'Не вдалося зафіксувати ігрову позицію персонажа.')
		return
	end
	local origin = {
		x = savedPosition.x,
		y = savedPosition.y,
		z = savedPosition.z,
		heading = savedPosition.heading,
	}
	sequence = sequence + 1
	local session = {
		id = sequence,
		characterId = characterId,
		origin = origin,
		capture = nil,
		batchSeen = {},
		batchInitialized = {},
	}
	sessions[playerSource] = session
	if not Volia.UI.Screens.set(playerSource, 'photo-studio', { sessionId = session.id, gender = 1 }) then
		sessions[playerSource] = nil
		TriggerEvent('volia:player:character:playing', playerSource, characterId)
		replyError(playerSource, 'Не вдалося відкрити сторінку зйомки сценаріїв.')
	else
		Volia.Admin.Operator.notice(playerSource, 'Фотостудію відкрито.')
	end
end)

Volia.UI.Requests.register('photo-studio-request', function(playerSource, request, done)
	sequence = sequence + 1
	local requestId, sessionId, action, data = sequence, request.sessionId, request.action, request.data
	local function result(_, _, response)
		done(response)
	end
	local session = sessions[playerSource]
	if type(requestId) ~= 'number' or requestId ~= math.floor(requestId) or requestId < 1 or requestId > 2147483647 then
		return
	end
	if session == nil or session.id ~= sessionId or not Dimension.isPrivate(playerSource) then
		result(playerSource, requestId, { ok = false, error = 'Режим зйомки недоступний.' })
		return
	end
	if action == 'close' then
		if session.capture ~= nil then
			result(
				playerSource,
				requestId,
				{ ok = false, error = 'Дочекайтеся завершення збереження кадру.' }
			)
			return
		end
		if not returnToCharacter(playerSource, session, 'photo-studio') then
			result(
				playerSource,
				requestId,
				{ ok = false, error = 'Не вдалося повернути вас до персонажа. Спробуйте ще раз.' }
			)
			return
		end
		releaseBatches(session)
		sessions[playerSource] = nil
		result(playerSource, requestId, { ok = true })
		return
	end
	if not allowed(playerSource) then
		result(playerSource, requestId, { ok = false, error = 'Недостатньо прав для зйомки сценаріїв.' })
		return
	end
	if action == 'batch-start' then
		if session.capture ~= nil then
			result(playerSource, requestId, { ok = false, error = 'Дочекайтеся завершення поточного кадру.' })
			return
		end
		if
			type(data) ~= 'table'
			or not Studio.supports(data.subject,data.gender)
		then
			result(playerSource, requestId, { ok = false, error = 'Некоректний сценарій пакетної зйомки.' })
			return
		end
		local scenarioId = ('%s_%s'):format(data.subject, data.gender == 1 and 'male' or 'female')
		if batchOwners[scenarioId] and batchOwners[scenarioId]~=session then
			result(playerSource,requestId,{ok=false,error='Цей сценарій уже знімає інший оператор.'});return
		end
		session.batchInitialized[scenarioId]=nil
		session.batchSeen[scenarioId]=nil
		batchOwners[scenarioId]=nil
		local cleared, clearResult = pcall(function()
			return exports[GetCurrentResourceName()]:clearPhotoStudioScenario(scenarioId)
		end)
		if not cleared or clearResult ~= true then
			result(playerSource, requestId, { ok = false, error = 'Не вдалося підготувати каталог сценарію.' })
			return
		end
		session.batchSeen[scenarioId] = {}
		batchOwners[scenarioId] = session
		session.batchInitialized[scenarioId] = true
		result(playerSource, requestId, { ok = true, scenarioId = scenarioId })
		return
	end
	if type(data) ~= 'table' then
		result(playerSource, requestId, { ok = false, error = 'Некоректний запит.' })
		return
	end
	if action ~= 'capture' then
		result(playerSource, requestId, { ok = false, error = 'Невідома дія.' })
		return
	end
	local minimumCaptureInterval = type(data) == 'table' and data.batchScenarioId ~= nil and 250 or 1500
	if session.capture ~= nil or Volia.Cooldowns.remaining('photo-studio:capture', playerSource) > 0 then
		result(playerSource, requestId, { ok = false, error = 'Зачекайте перед наступним кадром.' })
		return
	end
	if
		not Studio.supports(data.subject,data.gender)
		or type(data.code) ~= 'string'
		or #data.code < 1
		or #data.code > 100
		or (data.gender ~= 1 and data.gender ~= 2)
		or type(data.image) ~= 'string'
	then
		result(playerSource, requestId, { ok = false, error = 'Не обрано об’єкт зйомки.' })
		return
	end
	local asset = Studio.parseVariant(data.subject,data.code)
	if Studio.byId[data.subject].assetKind and not asset then
		result(playerSource,requestId,{ok=false,error='Некоректна модель або текстура одягу.'});return
	end
	local batchScenarioId = data.batchScenarioId
	if batchScenarioId ~= nil then
		local expectedScenarioId = ('%s_%s'):format(data.subject, data.gender == 1 and 'male' or 'female')
		if batchScenarioId ~= expectedScenarioId or session.batchInitialized[batchScenarioId] ~= true or batchOwners[batchScenarioId]~=session then
			result(playerSource, requestId, { ok = false, error = 'Пакетний сценарій не ініціалізований.' })
			return
		end
	end
	if GetResourceState('screencapture') ~= 'started' then
		result(playerSource, requestId, { ok = false, error = 'Сервіс знімків не запущений.' })
		return
	end
	if not Volia.Cooldowns.try('photo-studio:capture', minimumCaptureInterval, playerSource) then
		result(playerSource, requestId, { ok = false, error = 'Зачекайте перед наступним кадром.' })
		return
	end
	session.capture = requestId
	sequence = sequence + 1
	local genderName = data.gender == 1 and 'male' or 'female'
	local safeCode = data.code:gsub('[^%w_-]+', '_'):gsub('_+', '_'):gsub('^[_-]', ''):sub(1, 100)
	if safeCode == '' then
		session.capture = nil
		result(
			playerSource,
			requestId,
			{ ok = false, error = 'Код варіанта не можна використати для назви файлу.' }
		)
		return
	end
	local filename = ('%s-%s-%s-%s'):format(data.subject, safeCode, os.date('!%Y%m%d-%H%M%S'), sequence)
	local imageName = ('%s_%s_%s'):format(data.subject, genderName, safeCode)
	local relativePath = batchScenarioId ~= nil and ('captures/%s/images/%s.webp'):format(batchScenarioId, imageName)
		or ('captures/' .. filename .. '.webp')
	local metadata = { subject = data.subject, code = data.code, gender = data.gender, sessionId = session.id, origin = session.origin }
	metadata.asset = asset
	if asset and type(data.asset)=='table' then
		if type(data.asset.collection)=='string' and #data.asset.collection<=128 then asset.collection=data.asset.collection end
		if type(data.asset.localIndex)=='number' and data.asset.localIndex%1==0 and data.asset.localIndex>=0 and data.asset.localIndex<=99999 then asset.localIndex=data.asset.localIndex end
		metadata.build=type(data.build)=='number' and data.build or nil
	end
	metadata.pose = 'neutral'
	if type(data.noBlink) == 'boolean' then
		metadata.noBlink = data.noBlink
	end
	metadata.camera = {}
	if type(data.camera) == 'table' then
		local focus = data.camera.focus
		if focus == 'head' or focus == 'body' or focus == 'torso' or focus == 'full'
			or focus=='legs' or focus=='feet' or focus=='leftWrist' or focus=='rightWrist' then
			metadata.camera.focus = focus
		end
		for _, field in ipairs({ 'distance', 'horizontalOffset', 'angle', 'elevation', 'fov', 'height' }) do
			local value = data.camera[field]
			if type(value) == 'number' and value == value and math.abs(value) < 1000 then
				metadata.camera[field] = value
			end
		end
	end
	local imageDataUrl = data.image
	local image = decodeImage(imageDataUrl)
	data.image = nil
	if image == nil then
		session.capture = nil
		result(
			playerSource,
			requestId,
			{ ok = false, error = 'Обрізаний кадр має некоректний формат або розмір.' }
		)
		return
	end
	metadata.crop = { shape = 'square', width = 1024, height = 1024 }
	if batchScenarioId ~= nil then
		local seen = session.batchSeen[batchScenarioId]
		if seen[data.code] then
			session.capture=nil
			result(playerSource,requestId,{ok=false,error='Цей варіант уже є в маніфесті сценарію.'});return
		end
		local item = {id=data.code, metadata=metadata, image=('images/%s.webp'):format(imageName)}
		local written, writeResult = pcall(function()
			return exports[GetCurrentResourceName()]:writePhotoStudioBatchCapture(batchScenarioId,imageName,imageDataUrl,json.encode(item))
		end)
		if not written or writeResult ~= true then
			session.capture = nil
			result(playerSource, requestId, { ok = false, error = 'Не вдалося зберегти пакетний знімок.' })
			return
		end
		seen[data.code]=true
	else
		if not SaveResourceFile(GetCurrentResourceName(), relativePath, image, #image) then
			session.capture = nil
			result(playerSource, requestId, { ok = false, error = 'Не вдалося зберегти квадратний кадр.' })
			return
		end
		SaveResourceFile(GetCurrentResourceName(), 'captures/' .. filename .. '.json', json.encode(metadata), -1)
	end
	session.capture = nil
	result(playerSource, requestId, { ok = true, path = relativePath })
end)

AddEventHandler('playerDropped', function()
	local playerSource = tonumber(source)
	local session = sessions[playerSource]
	if session ~= nil then
		releaseBatches(session)
		sessions[playerSource] = nil
	end
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end
	for playerSource, session in pairs(sessions) do
		if GetPlayerName(playerSource) ~= nil then
			if returnToCharacter(playerSource, session, 'photo-studio') then
				sessions[playerSource] = nil
			else
				Volia.Logger.error(
					('Не вдалося повернути персонажа %s після зупинки зйомки сценаріїв.'):format(
						tostring(session.characterId)
					)
				)
			end
		end
	end
end)
