using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;

/// <summary>
/// Створює користувача та зберігає його дані.
/// </summary>
public sealed class CreateUserUseCase(IUserRepository userRepository)
{
	public async Task<User> ExecuteAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		User pendingUser = User.Create(identifiers);

		UserId id = await userRepository.SaveAsync(
			pendingUser.Data,
			cancellationToken: cancellationToken);

		return new User(id, pendingUser.Data);
	}
}
