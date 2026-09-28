using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary;

using UserAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Users.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Визначає або створює користувача під час підключення до сервера.
/// </summary>
public sealed class UserResolver(
	UserRepository userRepository,
	CharacterCreateUseCase createCharacter,
	InventoryResolver inventoryResolver,
	IUnitOfWork unitOfWork)
{
	public async Task<UserAggregate> ResolveAsync(
		string fivem,
		string license,
		string discord,
		CancellationToken cancellationToken = default)
	{
		UserAggregate? user = await userRepository.FindByLicenseAsync(
			license,
			cancellationToken);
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

		UserData data = UserData.Create(fivem, license, discord);
		(UserAggregate User, bool Created) createResult = await unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			(UserAggregate User, bool Created) result = await userRepository.CreateOrFindAsync(
				data,
				transactionCancellationToken);
			if (!result.Created)
			{
				return result;
			}

			UserId userId = result.User.Id;
			UserPrimaryInventory userInventory = await inventoryResolver.ResolveAsync<UserPrimaryInventory>(
				UserPrimaryInventory.IdFor(userId),
				createIfMissing: true,
				transactionCancellationToken);

			_ = await createCharacter.ExecuteAsync(
				new CharacterCreateParameters(
					userInventory,
					new InventoryOperationContext(
						new(InventoryCodeValues.Operation.Sources.Registration),
						userId.Value,
						new(InventoryCodeValues.Operation.Actors.User),
						userId.Value)),
				transactionCancellationToken);

			return result;
		}, cancellationToken);

		return createResult.User;
	}
}
