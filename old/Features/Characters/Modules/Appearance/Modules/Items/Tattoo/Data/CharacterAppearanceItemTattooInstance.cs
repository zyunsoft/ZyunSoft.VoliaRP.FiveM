using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;

/// <summary>
/// Типізовані змінні дані екземпляра tattoo для конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooInstance(
	ItemInstanceId ItemInstanceId,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity
);
