local ServiceClient = Volia.ServiceClient
local Middleware = ServiceClient.Core.Middleware or {}

Middleware.Chains = Middleware.Chains or {}

---@param context table
---@param done fun(error: ServiceError|nil)
function Middleware.run(context, done)
	local chain = Middleware.Chains[context.scope]
	local index = 1

	local function next(error)
		if error ~= nil then
			return done(error)
		end

		local middleware = chain[index]
		index = index + 1

		if middleware == nil then
			return done(nil)
		end

		middleware(context, next)
	end

	next(nil)
end

ServiceClient.Core.Middleware = Middleware
