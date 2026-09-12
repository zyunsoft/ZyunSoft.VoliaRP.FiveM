using System.Diagnostics.CodeAnalysis;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Відповідь із моделлю персонажа та його предметами зовнішності.
/// </summary>
public sealed class CharacterResponse : CharacterModel
{
	public CharacterAppearanceItemsModel AppearanceItems { get; }

	[SetsRequiredMembers]
	private CharacterResponse(CharacterWithAppearanceItems character)
		: base(character.Character)
	{
		ArgumentNullException.ThrowIfNull(character);

		AppearanceItems = CharacterAppearanceItemsModel.FromDomain(character.AppearanceItems);
	}

	public static CharacterResponse FromDomain(CharacterWithAppearanceItems character)
	{
		ArgumentNullException.ThrowIfNull(character);

		return new CharacterResponse(character);
	}
}
