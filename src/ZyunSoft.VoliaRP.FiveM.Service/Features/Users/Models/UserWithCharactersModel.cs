using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

/// <summary>
/// Модель користувача разом із його персонажами.
/// </summary>
public sealed class UserWithCharactersModel : UserModel
{
	public required IReadOnlyList<CharacterDetailsModel> Characters { get; init; }

	public static UserWithCharactersModel FromDomain(
		User user,
		IReadOnlyList<CharacterDetails> characters)
	{
		ArgumentNullException.ThrowIfNull(user);
		ArgumentNullException.ThrowIfNull(characters);

		UserModel userModel = FromDomain(user.Data, user.Id.Value);

		return new UserWithCharactersModel
		{
			Id = userModel.Id,
			FiveM = userModel.FiveM,
			License = userModel.License,
			Discord = userModel.Discord,
			CreatedAt = userModel.CreatedAt,
			UpdatedAt = userModel.UpdatedAt,
			Characters = [.. characters.Select(static character => CharacterDetailsModel.FromDomain(character))]
		};
	}
}
