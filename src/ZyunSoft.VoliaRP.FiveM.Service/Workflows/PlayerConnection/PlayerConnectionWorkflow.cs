using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection;

/// <summary>
/// Готує користувача до підключення до сервера.
/// </summary>
public sealed class PlayerConnectionWorkflow(
	UserRepository userRepository,
	CreateUserUseCase createUser)
{
	public async Task<User> ExecuteAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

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

		if (user.Data.State.Lifecycle != UserStateLifecycle.CharacterSelection)
		{
			user.BeginCharacterSelection();
			_ = await userRepository.SaveAsync(user, cancellationToken);
		}

		// TODO: перевірити, чи має користувач активне покарання.
		return user;
	}
}
