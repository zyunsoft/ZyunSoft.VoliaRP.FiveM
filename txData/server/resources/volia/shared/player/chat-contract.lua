Volia = Volia or {}
Volia.Player = Volia.Player or {}

local source = assert(
	LoadResourceFile(GetCurrentResourceName(), 'shared/player/chat-message-types.json'),
	'Не завантажено контракт чату'
)
local contract = json.decode(source)
assert(
	type(contract) == 'table'
		and contract.version == 1
		and type(contract.types) == 'table'
		and type(contract.limits) == 'table'
		and type(contract.schema) == 'table'
		and type(contract.models) == 'table'
		and type(contract.required) == 'table',
	'Некоректний контракт чату'
)

local requiredModels = {
	'request',
	'serverCanonicalMessage',
	'recipientAuthorSignature',
	'recipientMessage',
	'recipientEnvelope',
	'acknowledgement',
	'uiMessage',
	'uiDeliveryStates',
}
local modelFields = {}
for _, modelName in ipairs(requiredModels) do
	local fields = contract.models[modelName]
	assert(type(fields) == 'table' and #fields > 0, 'Не задано модель чату: ' .. modelName)
	local set = {}
	for _, field in ipairs(fields) do
		assert(type(field) == 'string' and field ~= '' and not set[field], 'Некоректне поле моделі чату: ' .. modelName)
		set[field] = true
	end
	modelFields[modelName] = set
end

local Chat = { Contract = contract, types = {}, modelFields = modelFields }
local requiredFields = {}
local requiredModelAliases = { acknowledgementSuccess = 'acknowledgement', acknowledgementFailure = 'acknowledgement' }
for modelName, fields in pairs(contract.required) do
	local allowedFields = modelFields[requiredModelAliases[modelName] or modelName]
	assert(type(fields) == 'table' and allowedFields, 'Некоректна модель обов’язкових полів чату: ' .. tostring(modelName))
	local required = {}
	for _, field in ipairs(fields) do
		assert(type(field) == 'string' and allowedFields[field] and not required[field], 'Некоректне обов’язкове поле моделі чату: ' .. modelName)
		required[field] = true
	end
	requiredFields[modelName] = required
end
function Chat.hasOnlyModelFields(value, modelName)
	local fields = modelFields[modelName]
	if type(value) ~= 'table' or not fields then return false end
	for key in pairs(value) do if not fields[key] then return false end end
	return true
end
function Chat.hasRequiredModelFields(value, modelName)
	local required = requiredFields[modelName]
	if type(value) ~= 'table' or not required then return false end
	for field in pairs(required) do if value[field] == nil then return false end end
	return true
end
local caseRules = { preserve = true, ['lower-first'] = true, ['upper-first'] = true }
local endingRules = { preserve = true, period = true }
local sources = { player = true, server = true }
for _, definition in ipairs(contract.types) do
	assert(type(definition.id) == 'string' and not Chat.types[definition.id], 'Некоректний або повторний тип чату')
	assert(sources[definition.source] and type(definition.send) == 'boolean', 'Некоректне правило джерела чату: ' .. definition.id)
	assert(definition.routing == 'proximity', 'Некоректне правило маршрутизації чату: ' .. definition.id)
	assert(definition.personalization == 'acquaintance', 'Некоректне правило персоналізації чату: ' .. definition.id)
	assert(
		type(definition.formatting) == 'table'
			and caseRules[definition.formatting['case']]
			and endingRules[definition.formatting.ending],
		'Некоректне правило форматування чату: ' .. definition.id
	)
	assert(type(definition.metadata) == 'table' and type(definition.presentation) == 'table', 'Некоректні метадані типу чату')
	Chat.types[definition.id] = definition
end

function Chat.hasValidMetadata(typeId, metadata)
	local definition = Chat.types[typeId]
	if not definition or type(metadata) ~= 'table' then return false end
	local schema = definition.metadata or {}
	for key, allowedValues in pairs(schema) do
		local value = metadata[key]
		local found = false
		for _, allowed in ipairs(allowedValues) do
			if value == allowed then found = true break end
		end
		if not found then return false end
	end
	for key in pairs(metadata) do if schema[key] == nil then return false end end
	return true
end

assert(contract.limits.maximumHistory >= 5000, 'Контракт історії чату має зберігати щонайменше 5000 записів')
Volia.Player.Chat = Chat
