-- Server-owned TOTP setup and verification. Never publishes encrypted records.
local Settings = Volia.Player.Settings
local Connection = Volia.ServiceClient.Server.PlayerConnection
local Requests = Volia.UI.Requests
local Factor = {}
Volia.Player.TwoFactor = Factor
local pending, verified, writes, canonical = {}, {}, {}, {}
local resource = GetCurrentResourceName()
local maxFailures, windowSeconds = 5, 60

local function crypto(name, ...)
	local args = {...}
	local ok, result = pcall(function() return exports[resource][name](exports[resource], table.unpack(args)) end)
	if ok then return result, true end
	-- Never print exception text: it may contain credentials or a provisioning URI.
	Volia.Logger.error(('Двофакторна автентифікація: серверна операція %s завершилася помилкою.'):format(name))
	return nil, false
end
local function rawRecord(connection)
	local known = connection and canonical[connection.userId]
	if known then return known.item end
	local value = connection and connection.settings and connection.settings.twoFactor
	if value == json.null then return nil end
	return value
end
local function record(connection)
	local value = rawRecord(connection)
	if type(value) == 'table' and value.disabled == true and type(value.id) == 'string'
		and #value.id == 32 and value.id:match('^[0-9a-f]+$') then return nil end
	return value
end
local function validRecord(value)
	return type(value) == 'table' and type(value.id) == 'string' and #value.id == 32
		and value.id:match('^[0-9a-f]+$') ~= nil and type(value.secret) == 'table'
end
local resumeWrite
local function connectionFor(source)
	local connection = Connection.get(source)
	if not connection or type(connection.userId) ~= 'string' or #connection.userId > 96 or not connection.userId:match('^[%w%-]+$') or type(connection.settings) ~= 'table' then return nil end
	resumeWrite(source, connection.userId)
	return connection
end
local function screenIs(source, name)
	local screen = Volia.UI.Screens.get(source)
	return type(screen) == 'table' and screen.id == name
end
local function accountKey(prefix, userId, credentialId)
	return 'volia:2fa:' .. prefix .. ':' .. userId .. (credentialId and ':' .. credentialId or '')
end
local function available()
	return crypto('twoFactorAvailable') == true
end
-- A durable intent closes the uncertain-outcome gap after HTTP failure or resource restart.
-- Repeating the same PUT is idempotent. Keep all sessions blocked until acknowledged.
local function retryWrite(source, userId, write)
	if writes[userId] ~= write or write.running or write.scheduled or write.corrupt then return end
	write.running = true
	Settings.writeTwoFactor(source, userId, write.item, write.expected, function(saved)
		if writes[userId] ~= write then return end
		write.running = false
		if not saved then
			write.scheduled = true
			write.retryDelay = math.min((write.retryDelay or 2500) * 2, 60000)
			SetTimeout(write.retryDelay, function() write.scheduled = false; retryWrite(source, userId, write) end)
			return
		end
		canonical[userId] = {item=write.item}
		DeleteResourceKvp(accountKey('write', userId))
		writes[userId] = nil
		if write.done then write.done() end
	end)
end
resumeWrite = function(source, userId)
	local write = writes[userId]
	if not write then
		local raw = GetResourceKvpString(accountKey('write', userId))
		if not raw then return end
		local ok, value = pcall(json.decode, raw)
		if not ok or type(value) ~= 'table' or type(value.enabled) ~= 'boolean'
			or (value.enabled and not validRecord(value.item))
			or (not value.enabled and (type(value.item) ~= 'table' or value.item.disabled ~= true))
			or value.expected == nil then
			writes[userId] = {corrupt=true}
			Volia.Logger.error('Пошкоджено журнал збереження двофакторної автентифікації.')
			return
		end
		write = value
		writes[userId] = write
	end
	retryWrite(source, userId, write)
end
local function beginWrite(source, connection, enabled, item, done)
	local userId = connection.userId
	local expected = rawRecord(connection) or json.null
	local write = {enabled=enabled, item=item, expected=expected, done=done}
	SetResourceKvp(accountKey('write', userId), json.encode({enabled=enabled, item=item, expected=expected}))
	writes[userId] = write
	retryWrite(source, userId, write)
end
local function readFailures(userId)
	local raw = GetResourceKvpString(accountKey('fail', userId))
	if not raw then return {count=0, untilTime=0} end
	local ok, value = pcall(json.decode, raw)
	if not ok or type(value) ~= 'table' or type(value.count) ~= 'number' or type(value.untilTime) ~= 'number' then
		-- Corrupt state is not treated as a fresh unlimited attempt budget.
		return {count=maxFailures, untilTime=os.time()+windowSeconds}
	end
	if value.untilTime <= os.time() then return {count=0, untilTime=0} end
	return value
end
local function checkCode(connection, item, code)
	local failures = readFailures(connection.userId)
	if failures.count >= maxFailures then return false, 'Забагато спроб. Зачекайте та повторіть.' end
	local counter, cryptoOk = crypto('twoFactorCheck', connection.userId, item, code, os.time())
	if not cryptoOk or counter == -1 then return false, 'Перевірка недоступна. Зверніться до адміністратора.' end
	local last = GetResourceKvpInt(accountKey('step', connection.userId, item.id))
	if type(counter) ~= 'number' or counter <= last then
		if failures.count == 0 then failures.untilTime = os.time() + windowSeconds end
		failures.count = failures.count + 1
		SetResourceKvp(accountKey('fail', connection.userId), json.encode(failures))
		return false, 'Код неправильний або вже використаний.'
	end
	-- KVP is updated synchronously before granting a session; replay state survives resource restarts.
	SetResourceKvpInt(accountKey('step', connection.userId, item.id), counter)
	DeleteResourceKvp(accountKey('fail', connection.userId))
	return true
end
function Factor.isAllowed(source)
	local connection = connectionFor(source)
	if not connection then return false end
	if writes[connection.userId] then return false end
	local item = record(connection)
	if item == nil then return true end
	if not validRecord(item) or not available() then return false end
	local session = verified[tostring(source)]
	return session ~= nil and session.userId == connection.userId and session.credentialId == item.id
end
local function respond(done, message) done({ok=false, error=message}) end
Requests.register('two-factor-status', function(source, _, done)
	local connection = connectionFor(source)
	if not connection then return respond(done, 'Сесія користувача недоступна.') end
	local item = record(connection)
	done({ok=true, enabled=item ~= nil, pending=writes[connection.userId] ~= nil, verified=Factor.isAllowed(source), available=available() and (item == nil or validRecord(item))})
end)
Requests.register('two-factor-enroll', function(source, _, done)
	local connection = connectionFor(source)
	if not connection or not screenIs(source, 'game') then return respond(done, 'Налаштування доступне в грі.') end
	if record(connection) ~= nil or writes[connection.userId] then return respond(done, 'Двофакторну автентифікацію вже увімкнено або налаштування зберігається.') end
	if not available() then return respond(done, 'Двофакторна автентифікація ще не налаштована на сервері.') end
	local result = crypto('twoFactorPrepare', connection.userId)
	if type(result) ~= 'table' or not validRecord(result.record) or type(result.uri) ~= 'string' then return respond(done, 'Не вдалося підготувати налаштування.') end
	pending[tostring(source)] = {userId=connection.userId, item=result.record, expires=os.time()+600}
	done({ok=true, uri=result.uri})
end)
Requests.register('two-factor-cancel', function(source, _, done)
	pending[tostring(source)] = nil
	done({ok=true})
end)
Requests.register('two-factor-confirm', function(source, data, done)
	local connection = connectionFor(source)
	local setup = pending[tostring(source)]
	if not connection or not screenIs(source, 'game') or not setup or setup.userId ~= connection.userId or setup.expires <= os.time()
		or record(connection) ~= nil or writes[connection.userId] then return respond(done, 'Налаштування застаріло. Почніть знову.') end
	local ok, errorMessage = checkCode(connection, setup.item, data.code)
	if not ok then return respond(done, errorMessage) end
	beginWrite(source, connection, true, setup.item, function()
		if pending[tostring(source)] == setup then pending[tostring(source)] = nil end
		if Connection.get(source) == connection then
			verified[tostring(source)] = {userId=connection.userId, credentialId=setup.item.id}
		end
		done({ok=true, enabled=true})
	end)
end)
Requests.register('two-factor-verify', function(source, data, done)
	local connection = connectionFor(source)
	if not connection or not (screenIs(source, 'character-selection') or screenIs(source, 'game')) then return respond(done, 'Сесія недоступна.') end
	local item = record(connection)
	if item == nil then return done({ok=true}) end
	if not validRecord(item) or not available() then return respond(done, 'Перевірка недоступна. Зверніться до адміністратора.') end
	local ok, errorMessage = checkCode(connection, item, data.code)
	if not ok then return respond(done, errorMessage) end
	verified[tostring(source)] = {userId=connection.userId, credentialId=item.id}
	done({ok=true})
end)
Requests.register('two-factor-disable', function(source, data, done)
	local connection = connectionFor(source)
	if not connection or not screenIs(source, 'game') then return respond(done, 'Налаштування доступне в грі.') end
	local item = record(connection)
	if not validRecord(item) or not Factor.isAllowed(source) or writes[connection.userId] then return respond(done, 'Підтвердження недоступне.') end
	local ok, errorMessage = checkCode(connection, item, data.code)
	if not ok then return respond(done, errorMessage) end
	local nonce = crypto('twoFactorNonce')
	if type(nonce) ~= 'string' or #nonce ~= 32 or not nonce:match('^[0-9a-f]+$') then return respond(done, 'Не вдалося підготувати зміну налаштування.') end
	beginWrite(source, connection, false, {disabled=true, id=nonce}, function()
		if Connection.get(source) == connection then verified[tostring(source)] = nil end
		done({ok=true, enabled=false})
	end)
end)
AddEventHandler('playerDropped', function() pending[tostring(source)] = nil; verified[tostring(source)] = nil end)
