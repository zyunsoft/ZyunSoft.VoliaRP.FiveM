using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;

/// <summary>
/// Рядок typed-таблиць tattoo-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemTattooModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	[JsonIgnore]
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required short Zone { get; init; }
	public required int OverlayId { get; init; }
	public required long InstanceId { get; init; }
	public required short Color { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemTattoo ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemTattoo(
			new CharacterAppearanceItemTattooDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemTattooZoneId(Zone),
				new CharacterAppearanceItemIndex(OverlayId)),
			new CharacterAppearanceItemTattooInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(Color),
				new CharacterAppearanceFactor(Opacity)));
	}

	public static CharacterAppearanceItemTattooModel FromDomain(CharacterAppearanceItemTattoo item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemTattooModel
		{
			ItemDefinitionId = item.Definition.ItemDefinitionId.Value,
			Name = item.Definition.Name,
			CollectionCode = item.Definition.CollectionCode.Value,
			Zone = item.Definition.Zone.Value,
			OverlayId = item.Definition.OverlayId.Value,
			InstanceId = item.InstanceId.Value,
			Color = item.Instance.Color.Index,
			Opacity = item.Instance.Opacity.Value
		};
	}
}
