using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush;

/// <summary>
/// Рядок typed-таблиць blush-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemBlushModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	public required string CollectionCode { get; init; }
	public required int StyleId { get; init; }
	public required long InstanceId { get; init; }
	public required short Color { get; init; }
	public required double Opacity { get; init; }

	internal CharacterAppearanceItemBlush ToDomain(InventoryItem item)
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemBlush(
			item,
			new CharacterAppearanceItemBlushDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				collectionCode,
				new CharacterAppearanceItemIndex(StyleId)),
			new CharacterAppearanceItemBlushInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(Color),
				new CharacterAppearanceFactor(Opacity)));
	}

	public static CharacterAppearanceItemBlushModel FromDomain(CharacterAppearanceItemBlush item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemBlushModel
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
