using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Рядок typed-таблиць hair-предмета зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemHairModel
{
	[JsonIgnore]
	public required long ItemDefinitionId { get; init; }
	[JsonIgnore]
	public required string Name { get; init; }
	public required string CollectionCode { get; init; }
	public required int DrawableId { get; init; }
	public required int TextureId { get; init; }
	public required long InstanceId { get; init; }
	public required short PrimaryColor { get; init; }
	public required short HighlightColor { get; init; }

	internal CharacterAppearanceItemHair ToDomain()
	{
		CharacterAppearanceItemCollectionCode collectionCode = new(CollectionCode);

		return new CharacterAppearanceItemHair(
			new CharacterAppearanceItemHairDefinition(
				new InventoryItemDefinitionId(ItemDefinitionId),
				Name,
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
			Name = item.Definition.Name,
			CollectionCode = item.Definition.CollectionCode.Value,
			DrawableId = item.Definition.DrawableId.Value,
			TextureId = item.Definition.TextureId.Value,
			InstanceId = item.InstanceId.Value,
			PrimaryColor = item.Instance.PrimaryColor.Index,
			HighlightColor = item.Instance.HighlightColor.Index
		};
	}
}
