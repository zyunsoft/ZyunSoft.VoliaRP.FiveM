using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard;

/// <summary>
/// Рядок typed-таблиць beard-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemBeardModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long InstanceId { get; init; }
	public required short Color { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemBeard ToDomain(InventoryItem item)
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemBeard(
			item,
			new CharacterAppearanceItemBeardDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemBeardInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(Color),
				new CharacterAppearanceFactor(Opacity)));
	}

	public static CharacterAppearanceItemBeardModel FromDomain(CharacterAppearanceItemBeard item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemBeardModel
		{
			ItemDefinitionId = item.Definition.ItemDefinitionId.Value,
			CollectionCode = item.Definition.CollectionCode.Value,
			StyleId = item.Definition.StyleId.Value,
			InstanceId = item.InstanceId.Value,
			Color = item.Instance.Color.Index,
			Opacity = item.Instance.Opacity.Value
		};
	}
}
