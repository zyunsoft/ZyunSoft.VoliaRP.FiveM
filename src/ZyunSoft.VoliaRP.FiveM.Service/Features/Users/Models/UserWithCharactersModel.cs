using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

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

	internal static UserWithCharactersModel CreateFromDomain(User user)
	{
		ArgumentNullException.ThrowIfNull(user);

		return new UserWithCharactersModel(FromDomain(user))
		{
			Characters = [.. user.Items
				.OrderBy(static item => item.Key)
				.Where(static item => item.Value is Character)
			.Select(static item => CharacterWithInventoryModel.CreateFromDomain((Character)item.Value))]
		};
	}
}
