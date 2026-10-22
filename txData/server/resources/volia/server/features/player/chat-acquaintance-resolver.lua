Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Resolver = {}

-- Стабільний хеш із сіллю сесії створює для кожної пари персонажів випадкове на вигляд,
-- але повторюване знайомство без необмеженого кешування пар.
function Resolver.create(seed)
	local salt = math.floor(tonumber(seed) or 0) % 2147483647
	if salt < 1 then salt = 1 end
	local instance = {}
	function instance.isAcquainted(firstCharacterId, secondCharacterId)
		if type(firstCharacterId) ~= 'string' or firstCharacterId == '' then return false end
		if type(secondCharacterId) ~= 'string' or secondCharacterId == '' then return false end
		if firstCharacterId == secondCharacterId then return true end
		local first, second = firstCharacterId, secondCharacterId
		if first > second then first, second = second, first end
		local value = salt
		local pair = first .. '\0' .. second
		for index = 1, #pair do value = (value * 131 + pair:byte(index)) % 2147483647 end
		return value % 100 < 50
	end
	return instance
end

local seed = (os.time() * 97 + GetGameTimer() * 31 + math.random(1, 2147483646)) % 2147483647
Volia.Player.ChatAcquaintanceResolver = Resolver.create(seed)
Volia.Player.ChatAcquaintanceResolverFactory = Resolver.create
