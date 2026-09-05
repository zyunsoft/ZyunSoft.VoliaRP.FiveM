using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases;

/// <summary>
/// Визначає або створює користувача за доступними ідентифікаторами.
/// </summary>
public sealed class ResolveUserUseCase(UserRepository userRepository)
{
	public async Task<User> ExecuteAsync(
		UserConnectionIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		User? user = await userRepository.FindByLicenseAsync(
			identifiers.License,
			cancellationToken);
		IReadOnlyList<User> matchedUsers = await userRepository.FindByAnyIdentifierAsync(
			identifiers,
			cancellationToken);

		if (user is not null)
		{
			if (matchedUsers.Any(matchedUser => matchedUser.Id != user.Id))
			{
				throw new UserIdentifierAlreadyAssignedException();
			}

			return user;
		}

		if (matchedUsers.Count > 0)
		{
			throw new UserIdentifierAlreadyAssignedException();
		}

		UserIdentifiers completeIdentifiers = identifiers.ToUserIdentifiers();
		UserData data = UserData.Create(completeIdentifiers);
		UserId id = await userRepository.SaveAsync(data, cancellationToken: cancellationToken);

		return new User(id, data);
	}
}
