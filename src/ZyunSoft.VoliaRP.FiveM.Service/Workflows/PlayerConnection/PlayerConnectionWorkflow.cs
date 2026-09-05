using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;
using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection;

/// <summary>
/// Готує користувача до підключення до сервера.
/// </summary>
public sealed class PlayerConnectionWorkflow(
	UserRepository userRepository,
	CreateUserUseCase createUser,
	CountryAccessPolicy countryAccessPolicy)
{
	public async Task<User> ExecuteAsync(
		UserIdentifiers identifiers,
		string? ipAddress,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		CountryAccessResult countryAccess = await countryAccessPolicy.CheckAsync(
			ipAddress,
			cancellationToken);
		if (countryAccess.IsBlocked)
		{
			throw new CountryBlockedException();
		}

		User? user = await userRepository.FindByIdentifiersAsync(identifiers, cancellationToken);
		if (user is null)
		{
			user = await userRepository.FindByAnyIdentifierAsync(identifiers, cancellationToken);
			if (user is not null)
			{
				throw new UserIdentifierAlreadyAssignedException();
			}

			user = await createUser.ExecuteAsync(identifiers, cancellationToken);
		}

		// TODO: перевірити, чи має користувач активне покарання.
		return user;
	}
}
