using System.Diagnostics.CodeAnalysis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Розширена модель персонажа з додатковими модулями.
/// </summary>
public sealed class CharacterDetailsModel : CharacterModel
{
	public required CharacterAppearanceItemsModel AppearanceItems { get; init; }

	[SetsRequiredMembers]
	private CharacterDetailsModel(CharacterDetails character)
		: base(character.Character)
	{
		ArgumentNullException.ThrowIfNull(character);

		AppearanceItems = CharacterAppearanceItemsModel.FromDomain(character.AppearanceItems);
	}

	public static CharacterDetailsModel FromDomain(CharacterDetails character)
	{
		ArgumentNullException.ThrowIfNull(character);

		return new CharacterDetailsModel(character);
	}
}
