using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;

/// <summary>
/// Типізовані змінні дані екземпляра tattoo для конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooInstance(
	ItemInstanceId ItemInstanceId,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity
);
