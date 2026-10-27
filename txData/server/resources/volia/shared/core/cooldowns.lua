Volia = Volia or {}

-- Each runtime owns its own instance. A server check remains authoritative.
local entries = {}
local buckets = {}
local localSubject = {}
local clockModulo = 4294967296
local Cooldowns = {}
Volia.Cooldowns = Cooldowns

local function validate(key, milliseconds, subject)
	assert(type(key) == 'string' and #key > 0 and #key <= 128, 'Invalid cooldown key')
	assert(type(milliseconds) == 'number' and milliseconds >= 0 and milliseconds <= 2147483647
		and milliseconds % 1 == 0, 'Invalid cooldown duration')
	assert(subject == nil or (type(subject) == 'string' and #subject > 0 and #subject <= 128)
		or (type(subject) == 'number' and subject == subject and math.abs(subject) ~= math.huge), 'Invalid cooldown subject')
end

local function remaining(entry, now)
	if not entry then return 0 end
	local elapsed = (now-entry.startedAt) % clockModulo
	return math.max(0, entry.duration-elapsed)
end

-- Explicit keys allow features to share a group or keep actions independent.
-- Subject identifies a player on the server and defaults to the local player on the client.
function Cooldowns.try(key, milliseconds, subject)
	validate(key, milliseconds, subject)
	subject = subject == nil and localSubject or subject
	local now = GetGameTimer()
	local group = entries[subject]
	local left = remaining(group and group[key], now)
	if left > 0 then return false, left end
	if milliseconds > 0 then
		if not group then group = {}; entries[subject] = group end
		group[key] = {startedAt=now, duration=milliseconds}
	elseif group then
		group[key] = nil
		if not next(group) then entries[subject] = nil end
	end
	return true, 0
end

function Cooldowns.remaining(key, subject)
	validate(key, 0, subject)
	subject = subject == nil and localSubject or subject
	local group = entries[subject]
	local left = remaining(group and group[key], GetGameTimer())
	if left == 0 and group then
		group[key] = nil
		if not next(group) then entries[subject] = nil end
	end
	return left
end

function Cooldowns.clear(key, subject)
	validate(key, 0, subject)
	subject = subject == nil and localSubject or subject
	local group = entries[subject]
	if group then
		group[key] = nil
		if not next(group) then entries[subject] = nil end
	end
end

function Cooldowns.clearSubject(subject)
	validate('subject', 0, subject)
	assert(subject ~= nil, 'Invalid cooldown subject')
	entries[subject] = nil
	buckets[subject] = nil
end

local function refill(bucket, now)
	local elapsed = (now-bucket.updatedAt) % clockModulo
	bucket.tokens = math.min(bucket.capacity, bucket.tokens + elapsed * bucket.rate / 1000)
	bucket.updatedAt = now
end

-- Token bucket for actions that allow a burst, such as chat messages.
function Cooldowns.take(key, capacity, ratePerSecond, subject)
	validate(key, 0, subject)
	assert(type(capacity) == 'number' and capacity >= 1 and capacity <= 1000000 and capacity % 1 == 0, 'Invalid rate capacity')
	assert(type(ratePerSecond) == 'number' and ratePerSecond > 0 and ratePerSecond <= 1000000, 'Invalid refill rate')
	subject = subject == nil and localSubject or subject
	local now = GetGameTimer()
	local group = buckets[subject]
	if not group then group = {}; buckets[subject] = group end
	local bucket = group[key]
	if not bucket then
		bucket = {tokens=capacity, capacity=capacity, rate=ratePerSecond, updatedAt=now}
		group[key] = bucket
	else
		refill(bucket, now)
		bucket.capacity, bucket.rate = capacity, ratePerSecond
		bucket.tokens = math.min(bucket.tokens, capacity)
	end
	if bucket.tokens < 1 then return false, math.ceil((1-bucket.tokens) * 1000 / ratePerSecond) end
	bucket.tokens = bucket.tokens-1
	return true, 0
end

function Cooldowns.clearRate(key, subject)
	validate(key, 0, subject)
	subject = subject == nil and localSubject or subject
	local group = buckets[subject]
	if group then
		group[key] = nil
		if not next(group) then buckets[subject] = nil end
	end
end

function Cooldowns.prune()
	local now = GetGameTimer()
	for subject, group in pairs(entries) do
		for key, entry in pairs(group) do
			if remaining(entry, now) == 0 then group[key] = nil end
		end
		if not next(group) then entries[subject] = nil end
	end
	for subject, group in pairs(buckets) do
		for key, bucket in pairs(group) do
			refill(bucket, now)
			if bucket.tokens >= bucket.capacity then group[key] = nil end
		end
		if not next(group) then buckets[subject] = nil end
	end
end
