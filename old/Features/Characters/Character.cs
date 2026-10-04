using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Персонаж як конкретний предмет інвентаря зі своїми даними.
/// </summary>
public sealed class Character : InventoryItem, IInventoryOwner
{
	/// <summary>
	/// Тип предмета персонажа.
	/// </summary>
	public static readonly InventoryItemType ItemType = new(
		InventoryCodeValues.Character.ItemType);

	internal Character(InventoryItem item, CharacterData data)
		: base((item ?? throw new ArgumentNullException(nameof(item))).Id, item.Data)
	{
		ArgumentNullException.ThrowIfNull(data);
		if (item.Data.Definition.Type != ItemType ||
			item.Data.Definition.IsStackable || item.Data.Quantity > 1)
		{
			throw new CharacterItemInvalidException();
		}

		CharacterData = data;
	}

	/// <summary>
	/// Створює порожнього персонажа в режимі створення.
	/// </summary>
	public static Character Create(
		InventoryItem item,
		CharacterGender gender = CharacterGender.Male)
	{
		ArgumentNullException.ThrowIfNull(item);
		if (item.Data.Quantity != 1)
		{
			throw new CharacterItemInvalidException();
		}

		return new Character(
			item,
			CharacterData.Create(DateTimeOffset.UtcNow, gender));
	}

	/// <summary>
	/// Змінює стать персонажа під час його створення.
	/// </summary>
	public void ChangeGender(CharacterGender gender)
	{
		if (CharacterData.Status != CharacterStatus.Creating)
		{
			throw new CharacterGenderChangeNotAllowedException();
		}

		if (CharacterData.Gender == gender)
		{
			return;
		}

		CharacterData = CharacterData with
		{
			Gender = gender,
			AppearanceSettings = CharacterAppearanceSettings.CreateDefault(gender),
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public void Rename(CharacterName name)
	{
		CharacterData = CharacterData with
		{
			Name = name,
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public void ApplyAppearanceSettings(CharacterAppearanceSettings appearanceSettings)
	{
		ArgumentNullException.ThrowIfNull(appearanceSettings);

		CharacterData = CharacterData with
		{
			AppearanceSettings = appearanceSettings,
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	/// <summary>
	/// Оновлює поточну позицію персонажа.
	/// </summary>
	public void UpdatePosition(CharacterPosition position)
	{
		CharacterData = CharacterData with
		{
			Position = position,
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public ItemInstanceId ItemInstanceId => Id;

	public InventoryOwnerType InventoryOwnerType => CharacterInventory.OwnerType;

	public long InventoryOwnerId => Id.Value;

	public CharacterData CharacterData { get; private set; }

	protected override InventoryItem WithData(InventoryItemData data)
	{
		return new Character(new InventoryItem(Id, data), CharacterData);
	}
}
