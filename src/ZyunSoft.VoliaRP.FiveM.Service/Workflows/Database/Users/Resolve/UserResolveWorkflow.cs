using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers.Exceptions;

using UserAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve;

/// <summary>
/// Визначає або створює користувача під час підключення до сервера.
/// </summary>
public sealed class UserResolveWorkflow(
	UserRepository userRepository,
	InventoryItemCreateUseCase createItem,
	InventoryResolveCommand inventoryResolveCommand,
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public async Task<UserAggregate> ExecuteAsync(
		UserResolveIdentifiers identifiers,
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
		UserId id = await unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			UserId userId = await userRepository.SaveAsync(
				data,
				cancellationToken: transactionCancellationToken);
			InventoryId userInventoryId = new(
				InventoryOwnerType.User,
				userId.Value,
				InventoryType.Primary);
			Inventory userInventory = await inventoryResolveCommand.ExecuteAsync(
				userInventoryId,
				createIfMissing: true,
				transactionCancellationToken);

			InventoryItem characterItem = (await createItem.ExecuteAsync(
				new InventoryItemCreateParameters(
					userInventory,
					InventoryItemCodes.Character,
					1,
					new InventoryOperationContext(
						InventoryOperationSourceType.UserRegistration,
						userId.Value,
						InventoryOperationActorType.User,
						userId.Value)),
				transactionCancellationToken)).Value;

			_ = await characterRepository.SaveAsync(
				Character.CreateDraft(characterItem.Id),
				transactionCancellationToken);

			return userId;
		}, cancellationToken);

		return new UserAggregate(id, data);
	}
}
