using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Overlay;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Persistence;

/// <summary>
/// Рядок таблиці специфічних даних предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemModel
{
	public long ItemId { get; init; }
	public int ItemType { get; init; }
	public string DataJson { get; init; } = string.Empty;

	internal CharacterAppearanceItem ToDomain()
	{
		InventoryItemType itemType = new(ItemType);
		CharacterAppearanceItemData data = ItemType switch
		{
			InventoryCodeValues.Items.CharacterAppearance.Hair => Deserialize<CharacterAppearanceHairItemData>(),
			InventoryCodeValues.Items.CharacterAppearance.Eyebrow
				or InventoryCodeValues.Items.CharacterAppearance.Beard
				or InventoryCodeValues.Items.CharacterAppearance.Makeup
				or InventoryCodeValues.Items.CharacterAppearance.Blush
				or InventoryCodeValues.Items.CharacterAppearance.Lipstick => Deserialize<CharacterAppearanceOverlayItemData>(),
			InventoryCodeValues.Items.CharacterAppearance.Tattoo => Deserialize<CharacterAppearanceTattooItemData>(),
			_ => throw new CharacterAppearanceItemDataTypeInvalidException()
		};

		return CharacterAppearanceItem.Create(new InventoryItemId(ItemId), itemType, data);
	}

	internal static CharacterAppearanceItemModel FromDomain(CharacterAppearanceItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		return new CharacterAppearanceItemModel
		{
			ItemId = item.Id.Value,
			ItemType = item.Type.Value,
			DataJson = JsonSerializer.Serialize(item.Data, item.Data.GetType())
		};
	}

	private TData Deserialize<TData>()
		where TData : CharacterAppearanceItemData
	{
		return JsonSerializer.Deserialize<TData>(DataJson)
			?? throw new CharacterAppearanceItemDataRequiredException();
	}
}
