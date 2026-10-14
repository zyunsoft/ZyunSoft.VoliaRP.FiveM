using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

/// <summary>
/// Модель користувача разом із персонажами для відповіді на підключення.
/// </summary>
public sealed class UserWithCharactersModel : UserModel
{
	private UserWithCharactersModel(UserModel user)
		: base(user)
	{
	}

	public IReadOnlyList<CharacterWithInventoryModel> Characters { get; private init; } = [];

	internal static UserWithCharactersModel CreateFromDomain(
		User user,
		DateTimeOffset now,
		InventoryItemModelFactory inventoryItemModelFactory)
	{
		ArgumentNullException.ThrowIfNull(user);
		ArgumentNullException.ThrowIfNull(inventoryItemModelFactory);

		return new UserWithCharactersModel(FromDomain(user))
		{
			Characters = [.. user.Items
				.OrderBy(static item => item.Key)
				.Where(static item => item.Value is Character)
				.Select(item => CharacterWithInventoryModel.CreateFromDomain(
					(Character)item.Value,
					now,
					inventoryItemModelFactory))]
		};
	}
}
