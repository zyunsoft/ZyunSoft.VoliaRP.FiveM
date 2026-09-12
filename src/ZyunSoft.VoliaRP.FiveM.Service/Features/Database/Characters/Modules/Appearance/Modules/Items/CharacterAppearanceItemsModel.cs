using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;

public sealed record CharacterAppearanceItemsModel(
	CharacterAppearanceItemStyleModel Beard,
	CharacterAppearanceItemStyleModel Blush,
	CharacterAppearanceItemStyleModel Eyebrow,
	CharacterAppearanceItemHairModel Hair,
	CharacterAppearanceItemStyleModel Lipstick,
	CharacterAppearanceItemStyleModel Makeup,
	IReadOnlyList<CharacterAppearanceItemTattooModel> Tattoos)
{
	public static CharacterAppearanceItemsModel FromDomain(CharacterAppearanceItems items)
	{
		return new CharacterAppearanceItemsModel(
			CharacterAppearanceItemStyleModel.FromDomain(items.Beard),
			CharacterAppearanceItemStyleModel.FromDomain(items.Blush),
			CharacterAppearanceItemStyleModel.FromDomain(items.Eyebrow),
			CharacterAppearanceItemHairModel.FromDomain(items.Hair),
			CharacterAppearanceItemStyleModel.FromDomain(items.Lipstick),
			CharacterAppearanceItemStyleModel.FromDomain(items.Makeup),
			[.. items.Tattoos.Select(static tattoo => CharacterAppearanceItemTattooModel.FromDomain(tattoo))]);
	}
}
