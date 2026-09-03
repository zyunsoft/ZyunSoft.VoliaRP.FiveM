AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source

	deferrals.defer()
	Wait(0)

	Volia.ServiceClient.Server.ServiceEvents.check(function(_, serviceError)
		if serviceError ~= nil then
			local status = serviceError.details and serviceError.details.status or {}
			local lastError = status.lastError or {}

			Volia.Logger.warning(
				('Підключення відхилено: обробник сервісних подій має стан %s [%s]: %s'):format(
					tostring(status.state),
					tostring(lastError.code or serviceError.code),
					tostring(lastError.message or serviceError.message)))

			return deferrals.done(
				'Сервер тимчасово недоступний. Спробуйте підключитися пізніше.')
		end

		local identifiers = Volia.PlayerIdentifiers.read(playerSource)

		if identifiers.fivem == nil then
			return deferrals.done(
				'Увійдіть у свій обліковий запис Cfx.re і повторіть спробу.')
		end

		if identifiers.discord == nil then
			return deferrals.done(
				'Прив’яжіть Discord до свого облікового запису Cfx.re та повторіть спробу.')
		end

		-- TODO: виконати типізований запит перевірки або завантаження гравця.
		deferrals.done()
	end)
end)
