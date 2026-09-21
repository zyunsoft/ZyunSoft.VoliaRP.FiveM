using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;

/// <summary>
/// Рядок typed-таблиць makeup-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemMakeupModel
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

	internal CharacterAppearanceItemMakeup ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemMakeup(
			new CharacterAppearanceItemMakeupDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemMakeupInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(Color),
				new CharacterAppearanceFactor(Opacity)));
	}

	public static CharacterAppearanceItemMakeupModel FromDomain(CharacterAppearanceItemMakeup item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemMakeupModel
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
