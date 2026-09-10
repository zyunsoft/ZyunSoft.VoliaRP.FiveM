using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems;

/// <summary>
/// Активні предмети зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItems
{
	internal CharacterAppearanceItems(
		CharacterAppearanceItemBeard beard,
		CharacterAppearanceItemBlush blush,
		CharacterAppearanceItemEyebrow eyebrow,
		CharacterAppearanceItemHair hair,
		CharacterAppearanceItemLipstick lipstick,
		CharacterAppearanceItemMakeup makeup,
		IReadOnlyList<CharacterAppearanceItemTattoo> tattoos)
	{
		ArgumentNullException.ThrowIfNull(tattoos);

		Beard = beard;
		Blush = blush;
		Eyebrow = eyebrow;
		Hair = hair;
		Lipstick = lipstick;
		Makeup = makeup;
		Tattoos = [.. tattoos];
	}

	public CharacterAppearanceItemBeard Beard { get; }

	public CharacterAppearanceItemBlush Blush { get; }

	public CharacterAppearanceItemEyebrow Eyebrow { get; }

	public CharacterAppearanceItemHair Hair { get; }

	public CharacterAppearanceItemLipstick Lipstick { get; }

	public CharacterAppearanceItemMakeup Makeup { get; }

	public IReadOnlyList<CharacterAppearanceItemTattoo> Tattoos { get; }
}
