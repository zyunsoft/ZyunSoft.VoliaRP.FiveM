using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Агрегат користувача FiveM.
/// </summary>
public sealed class User : Inventory
{
	public const int FirstCharacterSlot = 1;
	public const int SecondCharacterSlot = 2;
	public const int ThirdCharacterSlot = 3;

	/// <summary>
	/// Дані користувача.
	/// </summary>
	public UserData Data { get; }

	/// <summary>
	/// Налаштування облікового запису.
	/// </summary>
	public Dictionary<string, JsonElement> Settings => Data.Settings;

	internal User(UserData data)
		: base(InventoryOwnerTypeCodes.User)
	{
		ArgumentNullException.ThrowIfNull(data);

		Data = data;
	}

	internal User(Guid id, UserData data, long inventoryRevision = 0)
		: base(id, InventoryOwnerTypeCodes.User, inventoryRevision)
	{
		ArgumentNullException.ThrowIfNull(data);
		Data = data;
	}

	/// <summary>Повертає персонажів користувача у порядку позицій.</summary>
	public IReadOnlyList<Character> GetCharacters()
	{
		return [.. Items
			.Where(static item => item.Key is FirstCharacterSlot or SecondCharacterSlot or ThirdCharacterSlot)
			.OrderBy(static item => item.Key)
			.Select(static item => (Character)item.Value)];
	}

	/// <summary>Додає персонажа в конкретний слот користувача.</summary>
	public InventoryOperationItemChange AddCharacter(int slot, Character character)
	{
		ArgumentNullException.ThrowIfNull(character);
		if (slot is not (FirstCharacterSlot or SecondCharacterSlot or ThirdCharacterSlot))
		{
			throw new UserCharacterSlotInvalidException();
		}

		if (GetItem(slot) is not null)
		{
			throw new UserCharacterSlotOccupiedException();
		}

		return PlaceItem(slot, character);
	}

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		return slot is FirstCharacterSlot or SecondCharacterSlot or ThirdCharacterSlot
			&& item is Character;
	}

	/// <inheritdoc />
	protected override int? MaximumSlotCount => ThirdCharacterSlot;
}
