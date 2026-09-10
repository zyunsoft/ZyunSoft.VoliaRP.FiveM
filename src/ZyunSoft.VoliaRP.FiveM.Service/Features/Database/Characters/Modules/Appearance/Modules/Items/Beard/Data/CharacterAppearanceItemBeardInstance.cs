using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Data;

/// <summary>
/// Типізовані змінні дані екземпляра beard для конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceItemBeardInstance(
	ItemInstanceId ItemInstanceId,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity
);
