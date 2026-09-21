using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identity;

using UserAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Resolve;

/// <summary>
/// Визначає або створює користувача під час підключення до сервера.
/// </summary>
public sealed class UserResolveUseCase(
	UserRepository userRepository,
	InventoryItemCreateUseCase createItem,
	InventoryResolveCommand inventoryResolveCommand,
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public async Task<UserAggregate> ExecuteAsync(
		UserResolveExternalIdentifiers identifiers,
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

		UserExternalIdentifiers completeIdentifiers = identifiers.ToUserExternalIdentifiers();
		UserData data = UserData.Create(completeIdentifiers);
		UserId id = await unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			UserId userId = await userRepository.SaveAsync(
				data,
				cancellationToken: transactionCancellationToken);
			InventoryId userInventoryId = new(
				UserInventoryCodes.OwnerType,
				userId.Value,
				UserInventoryCodes.PrimaryInventoryType);
			Inventory userInventory = await inventoryResolveCommand.ExecuteAsync(
				userInventoryId,
				createIfMissing: true,
				transactionCancellationToken);

			InventoryItem characterItem = (await createItem.ExecuteAsync(
				new InventoryItemCreateParameters(
					userInventory,
					CharacterInventoryItemCodes.Character,
					1,
					new InventoryOperationContext(
						UserInventoryOperationCodes.RegistrationSourceType,
						userId.Value,
						UserInventoryOperationCodes.ActorType,
						userId.Value)),
				transactionCancellationToken)).Value;

			_ = await characterRepository.SaveAsync(
				Character.Create(characterItem.Id),
				transactionCancellationToken);

			return userId;
		}, cancellationToken);

		return new UserAggregate(id, data);
	}
}
