AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
	local State = Volia.ServiceClient.Server.State
	local unavailableMessage =
		'Сервер тимчасово недоступний. Спробуйте підключитися пізніше'

	local function getConnectionErrorMessage(serviceError)
		if serviceError.status ~= nil
			and serviceError.message ~= nil
			and serviceError.message ~= '' then
			return serviceError.message
		end

		return unavailableMessage
	end

	deferrals.defer()
	Wait(0)

	Volia.ServiceClient.Server.Events.check(function(_, serviceError)
		if serviceError ~= nil then
			local status = serviceError.details and serviceError.details.status or {}
			local lastError = status.lastError or {}

			Volia.Logger.warning(
				('Підключення відхилено: обробник сервісних подій має стан %s [%s]: %s'):format(
					tostring(status.state),
					tostring(lastError.code or serviceError.code),
					tostring(lastError.message or serviceError.message)))

			return deferrals.done(
				'Сервер тимчасово недоступний. Спробуйте підключитися пізніше')
		end

		local identifiers = Volia.PlayerIdentifiers.read(playerSource)

		if identifiers.fivem == nil then
			return deferrals.done(
				'Увійдіть у свій обліковий запис Cfx.re і повторіть спробу')
		end

		if identifiers.discord == nil then
			return deferrals.done(
				'Прив’яжіть Discord до свого облікового запису Cfx.re та повторіть спробу')
		end

		PlayerConnection.resolve(identifiers, function(response, connectionError)
			if connectionError ~= nil then
				Volia.Logger.warning(
					('Не вдалося підготувати гравця до підключення [%s]: %s'):format(
						tostring(connectionError.code),
						tostring(connectionError.message)))

				return deferrals.done(getConnectionErrorMessage(connectionError))
			end

			if response == nil or response.userId == nil then
				Volia.Logger.error('Сервіс не повернув ідентифікатор користувача')
				return deferrals.done(unavailableMessage)
			end

			State.bindPlayer(playerSource, response.userId)

			deferrals.done()
		end)
	end)
end)
