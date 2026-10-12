using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

using UserAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Users.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection;

/// <summary>
/// Визначає або створює користувача під час підключення до сервера.
/// </summary>
public sealed class UserConnectionUseCase(
	IUserRepository userRepository,
	CharacterCreateOperation characterCreateOperation,
	IUnitOfWork unitOfWork)
{
	private const CharacterGender DefaultCharacterGender = CharacterGender.Male;

	public async Task<UserAggregate> ExecuteAsync(
		string fivem,
		string license,
		string discord,
		CancellationToken cancellationToken = default)
	{
		UserAggregate? existingUser = await FindExistingAsync(
			fivem,
			license,
			discord,
			cancellationToken);
		if (existingUser is not null)
		{
			return existingUser;
		}

		UserData data = UserData.Create(fivem, license, discord);
		try
		{
			return await unitOfWork.ExecuteAsync(async transactionCancellationToken =>
			{
				UserAggregate createdUser = await userRepository.CreateAsync(
					data,
					transactionCancellationToken);
				_ = await characterCreateOperation.ExecuteAsync(
					new CharacterCreateParameters(
						createdUser,
						UserAggregate.FirstCharacterSlot,
						DefaultCharacterGender),
					transactionCancellationToken);
				return createdUser;
			}, cancellationToken);
		}
		catch (UserIdentifierAlreadyAssignedException)
		{
			UserAggregate? concurrentUser = await FindExistingAsync(
				fivem,
				license,
				discord,
				cancellationToken);
			if (concurrentUser is not null)
			{
				return concurrentUser;
			}

			throw;
		}
	}

	private async Task<UserAggregate?> FindExistingAsync(
		string fivem,
		string license,
		string discord,
		CancellationToken cancellationToken)
	{
		UserAggregate? user = await userRepository.FindByLicenseAsync(license, cancellationToken);
		IReadOnlyList<UserAggregate> matchedUsers = await userRepository.FindByAnyIdentifierAsync(
			fivem,
			license,
			discord,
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

		return null;
	}
}
