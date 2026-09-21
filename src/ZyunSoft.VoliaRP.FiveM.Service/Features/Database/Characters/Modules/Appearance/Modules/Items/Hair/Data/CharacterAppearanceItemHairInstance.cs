using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;

/// <summary>
/// Типізовані змінні дані екземпляра hair для конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceItemHairInstance(
	ItemInstanceId ItemInstanceId,
	CharacterAppearanceHairColor PrimaryColor,
	CharacterAppearanceHairColor HighlightColor
);
