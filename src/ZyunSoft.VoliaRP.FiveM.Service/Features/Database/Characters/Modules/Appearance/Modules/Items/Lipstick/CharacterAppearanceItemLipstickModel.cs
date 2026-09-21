using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick;

/// <summary>
/// Рядок typed-таблиць lipstick-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemLipstickModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	[JsonIgnore]
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long InstanceId { get; init; }
	public required short Color { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemLipstick ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemLipstick(
			new CharacterAppearanceItemLipstickDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemLipstickInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(Color),
				new CharacterAppearanceFactor(Opacity)));
	}

	public static CharacterAppearanceItemLipstickModel FromDomain(CharacterAppearanceItemLipstick item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemLipstickModel
		{
			ItemDefinitionId = item.Definition.ItemDefinitionId.Value,
			Name = item.Definition.Name,
			CollectionCode = item.Definition.CollectionCode.Value,
			StyleId = item.Definition.StyleId.Value,
			InstanceId = item.InstanceId.Value,
			Color = item.Instance.Color.Index,
			Opacity = item.Instance.Opacity.Value
		};
	}
}
