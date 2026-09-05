using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;
using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection;

/// <summary>
/// Готує користувача до підключення до сервера.
/// </summary>
public sealed class PlayerConnectionWorkflow(
	ResolveUserUseCase resolveUser,
	CountryAccessPolicy countryAccessPolicy)
{
	public async Task<User> ExecuteAsync(
		UserConnectionIdentifiers identifiers,
		string ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);
		if (string.IsNullOrWhiteSpace(ipAddress))
		{
			throw new PlayerConnectionIpRequiredException();
		}

		CountryAccessResult countryAccess = await countryAccessPolicy.CheckAsync(
			ipAddress,
			cancellationToken);
		if (countryAccess.IsBlocked)
		{
			throw new CountryBlockedException();
		}

		User user = await resolveUser.ExecuteAsync(identifiers, cancellationToken);

		// TODO: перевірити, чи має користувач активне покарання.
		return user;
	}
}
