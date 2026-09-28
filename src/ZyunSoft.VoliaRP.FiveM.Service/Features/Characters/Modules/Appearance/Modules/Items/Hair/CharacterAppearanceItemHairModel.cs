using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Рядок typed-таблиць hair-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemHairModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	public required string CollectionCode { get; init; }
	public required int DrawableId { get; init; }
	public required int TextureId { get; init; }
	public required long InstanceId { get; init; }
	public required short PrimaryColor { get; init; }
	public required short HighlightColor { get; init; }

	internal CharacterAppearanceItemHair ToDomain(InventoryItem item)
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemHair(
			item,
			new CharacterAppearanceItemHairDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				collectionCode,
				new CharacterAppearanceItemIndex(DrawableId),
				new CharacterAppearanceItemIndex(TextureId)),
			new CharacterAppearanceItemHairInstance(
				new ItemInstanceId(InstanceId),
				new CharacterAppearanceHairColor(PrimaryColor),
				new CharacterAppearanceHairColor(HighlightColor)));
	}

	public static CharacterAppearanceItemHairModel FromDomain(CharacterAppearanceItemHair item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new CharacterAppearanceItemHairModel
		{
			ItemDefinitionId = item.Definition.ItemDefinitionId.Value,
			CollectionCode = item.Definition.CollectionCode.Value,
			DrawableId = item.Definition.DrawableId.Value,
			TextureId = item.Definition.TextureId.Value,
			InstanceId = item.InstanceId.Value,
			PrimaryColor = item.Instance.PrimaryColor.Index,
			HighlightColor = item.Instance.HighlightColor.Index
		};
	}
}
