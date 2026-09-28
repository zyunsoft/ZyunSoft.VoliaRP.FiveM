using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;

/// <summary>
/// Інвентар предметів зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceInventory : CharacterInventory
{
	/// <summary>
	/// Тип інвентаря зовнішності персонажа.
	/// </summary>
	public static readonly InventoryType Type = new(InventoryCodeValues.Character.Inventories.Appearance);

	public static InventoryId IdFor(ItemInstanceId characterId)
	{
		return new(
		OwnerType,
		characterId.Value,
		Type);
	}

	internal CharacterAppearanceInventory(InventoryId id, InventoryData data) : base(id, data)
	{
		if (id.Type != Type)
		{
			throw new CharacterAppearanceInventoryTypeMismatchException();
		}
	}

	protected override Inventory WithData(InventoryData data)
	{
		return new CharacterAppearanceInventory(Id, data);
	}
}
