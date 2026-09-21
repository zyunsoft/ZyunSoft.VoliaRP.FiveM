using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Data;

/// <summary>
/// Типізовані змінні дані екземпляра makeup для конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceItemMakeupInstance(
	ItemInstanceId ItemInstanceId,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity
);
