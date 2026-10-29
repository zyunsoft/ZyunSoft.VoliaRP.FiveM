local ServiceClient = Volia.ServiceClient
local CommonMiddleware = ServiceClient.Core.Middleware.Common or {}
local buckets = {}

local function allow(source)
	local config = ServiceClient.Core.Config
	local now = GetGameTimer()
	local key = tostring(source)
	local bucket = buckets[key]

	if bucket == nil
		or Volia.Clock.elapsed(bucket.startedAt,now) >= config.playerRateLimitWindowMilliseconds then
		bucket = {
			startedAt = now,
			count = 0,
		}
		buckets[key] = bucket
	end

	if bucket.count >= config.playerRateLimitMaxRequests then
		local retryAfter = config.playerRateLimitWindowMilliseconds - (Volia.Clock.elapsed(bucket.startedAt,now))

		return false, ServiceClient.Core.Errors.create(
			'rate_limited',
			'Забагато запитів від гравця.',
			429,
			{
				retryAfterMilliseconds = math.max(0, retryAfter),
			})
	end

	bucket.count = bucket.count + 1
	return true, nil
end

---@param context table
---@param next fun(error: ServiceError|nil)
function CommonMiddleware.rateLimit(context, next)
	local allowed, error = allow(context.source)

	if not allowed then
		return next(error)
	end

	next(nil)
end

AddEventHandler('playerDropped', function()
	buckets[tostring(source)] = nil
end)

ServiceClient.Core.Middleware.Common = CommonMiddleware
