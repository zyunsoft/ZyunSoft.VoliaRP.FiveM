AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
	local State = Volia.ServiceClient.Server.State
	local unavailableMessage =
		'Сервер тимчасово недоступний. Спробуйте підключитися пізніше'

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
				'Прив’яжіть Discord до свого облікового запису https://portal.cfx.re/account/linked-accounts та повторіть спробу')
		end

		PlayerConnection.resolve(identifiers, function(response, connectionError)
			if connectionError ~= nil then
				Volia.Logger.warning(
					('Не вдалося підготувати гравця до підключення [%s]: %s'):format(
						tostring(connectionError.code),
						tostring(connectionError.message)))

				Wait(0)
				return deferrals.done(
					Volia.ServiceClient.Core.Client.getErrorMessage(
						connectionError,
						unavailableMessage))
			end

			if response == nil or response.userId == nil or response.state == nil then
				Volia.Logger.error('Сервіс не повернув ідентифікатор користувача')
				return deferrals.done(unavailableMessage)
			end

			State.apply(response.state, nil, function(stateError)
				if stateError ~= nil then
					Volia.Logger.error(
						('Не вдалося застосувати початковий стан користувача [%s]: %s'):format(
							tostring(stateError.code),
							tostring(stateError.message)))

					return deferrals.done(unavailableMessage)
				end

				State.preparePlayer(playerSource, response.userId)
				deferrals.done()
			end)
		end)
	end)
end)
