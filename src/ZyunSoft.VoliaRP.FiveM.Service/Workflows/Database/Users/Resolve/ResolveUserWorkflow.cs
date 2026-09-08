using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers.Exceptions;

using UserAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve;

/// <summary>
/// Визначає або створює користувача під час підключення до сервера.
/// </summary>
public sealed class ResolveUserWorkflow(UserRepository userRepository)
{
	public async Task<UserAggregate> ExecuteAsync(
		ResolveUserIdentifiers identifiers,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		UserAggregate? user = await userRepository.FindByLicenseAsync(
			identifiers.License,
			cancellationToken);
		IReadOnlyList<UserAggregate> matchedUsers = await userRepository.FindByAnyIdentifierAsync(
			identifiers.FiveM,
			identifiers.License,
			identifiers.Discord,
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

		return new UserAggregate(id, data);
	}
}
