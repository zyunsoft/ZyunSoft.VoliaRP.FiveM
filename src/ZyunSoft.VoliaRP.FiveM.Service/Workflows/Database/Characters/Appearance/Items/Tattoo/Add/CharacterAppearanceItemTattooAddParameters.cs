using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Add;

/// <summary>
/// Параметри додавання tattoo-предмета до appearance-інвентаря персонажа.
/// </summary>
public sealed record CharacterAppearanceItemTattooAddParameters(
	InventoryId AppearanceInventoryId,
	CharacterAppearanceItems AppearanceItems,
	string DefinitionCode,
	CharacterAppearanceItemCollectionCode CollectionCode,
	CharacterAppearanceItemTattooZoneId Zone,
	CharacterAppearanceItemIndex OverlayId,
	CharacterAppearanceHairColor Color,
	CharacterAppearanceFactor Opacity,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
