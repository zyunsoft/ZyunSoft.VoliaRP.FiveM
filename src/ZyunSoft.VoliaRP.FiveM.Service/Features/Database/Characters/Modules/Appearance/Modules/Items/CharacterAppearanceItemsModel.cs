using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;

public sealed record CharacterAppearanceItemsModel(
	CharacterAppearanceItemBeardModel Beard,
	CharacterAppearanceItemBlushModel Blush,
	CharacterAppearanceItemEyebrowModel Eyebrow,
	CharacterAppearanceItemHairModel Hair,
	CharacterAppearanceItemLipstickModel Lipstick,
	CharacterAppearanceItemMakeupModel Makeup,
	IReadOnlyList<CharacterAppearanceItemTattooModel> Tattoos)
{
	public static CharacterAppearanceItemsModel FromDomain(CharacterAppearanceItems items)
	{
		return new CharacterAppearanceItemsModel(
			CharacterAppearanceItemBeardModel.FromDomain(items.Beard),
			CharacterAppearanceItemBlushModel.FromDomain(items.Blush),
			CharacterAppearanceItemEyebrowModel.FromDomain(items.Eyebrow),
			CharacterAppearanceItemHairModel.FromDomain(items.Hair),
			CharacterAppearanceItemLipstickModel.FromDomain(items.Lipstick),
			CharacterAppearanceItemMakeupModel.FromDomain(items.Makeup),
			[.. items.Tattoos.Select(static tattoo => CharacterAppearanceItemTattooModel.FromDomain(tattoo))]);
	}
}
