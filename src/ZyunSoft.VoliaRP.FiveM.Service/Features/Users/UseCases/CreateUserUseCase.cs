using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;

/// <summary>
/// Створює користувача та зберігає його дані.
/// </summary>
public sealed class CreateUserUseCase(UserRepository userRepository)
{
	public async Task<User> ExecuteAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		UserData data = UserData.Create(identifiers);

		UserId id = await userRepository.SaveAsync(
			data,
			cancellationToken: cancellationToken);

		return new User(id, data);
	}
}
