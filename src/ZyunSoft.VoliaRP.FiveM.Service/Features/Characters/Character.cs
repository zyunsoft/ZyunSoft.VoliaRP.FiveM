using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Contracts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses;

using ClothingItem = ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Clothing;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Агрегат персонажа, який є предметом і водночас інвентарем.
/// </summary>
public sealed class Character : Inventory
{
	public CharacterVitalState VitalState { get; private set; } = CharacterVitalState.Healthy;
	public long StateObservedAt { get; private set; }
	public long PositionObservedAt { get; private set; }

	public const string CreationPositionSettingName = "creationPosition";
	public const int OutfitSlot = 1;
	public const int BackpackSlot = OutfitSlot + 1;
	public const int LensSlot = BackpackSlot + 1;
	public const int EquippedItemSlot = LensSlot + 1;
	public const int HotSlot1 = EquippedItemSlot + 1;
	public const int HotSlot2 = HotSlot1 + 1;
	public const int HotSlot3 = HotSlot2 + 1;
	public const int HotSlot4 = HotSlot3 + 1;
	public const int HotSlot5 = HotSlot4 + 1;
	public const int PocketSlotCount = 10;
	public const int FirstPocketSlot = HotSlot5 + 1;
	public const int LastPocketSlot = FirstPocketSlot + PocketSlotCount - 1;

	private Character(
		Guid id,
		long inventoryRevision,
		int? equippedItemReturnSlot,
		CharacterName name,
		CharacterDateOfBirth dateOfBirth,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		Dictionary<string, JsonElement> settings,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
		: base(id, InventoryOwnerTypeCodes.Character, inventoryRevision)
	{
		ArgumentNullException.ThrowIfNull(name);
		ArgumentNullException.ThrowIfNull(dateOfBirth);
		ArgumentNullException.ThrowIfNull(appearances);
		ArgumentNullException.ThrowIfNull(settings);

		if (!Enum.IsDefined(gender))
		{
			throw new CharacterGenderInvalidException();
		}

		if (!Enum.IsDefined(status))
		{
			throw new CharacterStatusInvalidException();
		}
		if (equippedItemReturnSlot is { } returnSlot
			&& !IsEquippedItemSourceSlot(returnSlot))
		{
			throw new InventorySlotUnavailableException();
		}

		EquippedItemReturnSlot = equippedItemReturnSlot;
		Name = name;
		DateOfBirth = dateOfBirth;
		Gender = gender;
		Status = status;
		Position = position;
		Appearances = appearances;
		Settings = settings;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
	}

	/// <summary>
	/// Ім’я та прізвище персонажа.
	/// </summary>
	public CharacterName Name { get; private set; }

	/// <summary>
	/// Дата народження персонажа.
	/// </summary>
	public CharacterDateOfBirth DateOfBirth { get; private set; }

	/// <summary>
	/// Стать персонажа.
	/// </summary>
	public CharacterGender Gender { get; private set; }

	/// <summary>
	/// Стан життєвого циклу персонажа.
	/// </summary>
	public CharacterStatus Status { get; private set; }

	/// <summary>Слот, звідки взяли поточний екіпірований предмет.</summary>
	public int? EquippedItemReturnSlot { get; private set; }

	/// <summary>
	/// Остання збережена позиція персонажа у світі.
	/// </summary>
	public CharacterPosition Position { get; private set; }

	/// <summary>
	/// Явні параметри зовнішності персонажа.
	/// </summary>
	public CharacterAppearances Appearances { get; private set; }

	/// <summary>
	/// Налаштування конкретного персонажа.
	/// </summary>
	public Dictionary<string, JsonElement> Settings { get; private set; }

	/// <summary>
	/// Час створення персонажа.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни персонажа.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; private set; }

	/// <summary>Чи містить активний аутфіт реальні предмети одягу.</summary>
	public bool HasClothing => GetItem(OutfitSlot) is ClothingOutfit outfit && outfit.GetItems().Count > 0;

	/// <summary>Повертає аутфіт, який обов’язково вдягнений на персонажа.</summary>
	public ClothingOutfit GetOutfit()
	{
		ClothingOutfit outfit = GetItem(OutfitSlot) as ClothingOutfit
			?? throw new InventoryItemNotPlacedException();
		if (!outfit.Gender.IsCompatibleWith(Gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		return outfit;
	}

	/// <summary>Розміщує у вдягненому аутфіті лише одяг, сумісний зі статтю персонажа.</summary>
	public InventoryOperationItemChange PlaceClothingInOutfit(ClothingItem clothing)
	{
		ArgumentNullException.ThrowIfNull(clothing);
		if (!clothing.Gender.IsCompatibleWith(Gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		return GetOutfit().PlaceItem(clothing);
	}

	/// <summary>Повертає вдягнений рюкзак або <see langword="null"/>, якщо слот порожній.</summary>
	public ClothingBackpack? GetBackpack()
	{
		if (GetItem(BackpackSlot) is not ClothingBackpack backpack)
		{
			return null;
		}

		if (!backpack.Gender.IsCompatibleWith(Gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		return backpack;
	}

	/// <summary>Повертає екіпірований предмет або <see langword="null"/>, якщо слот порожній.</summary>
	public InventoryItem? GetEquippedItem()
	{
		return GetItem(EquippedItemSlot);
	}

	/// <summary>Екіпірує предмет із кишені або швидкого доступу та запам’ятовує його слот.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipItemFromSlot(int sourceSlot)
	{
		if (!IsEquippedItemSourceSlot(sourceSlot)
			|| GetItem(sourceSlot) is not IEquippableInventoryItem)
		{
			throw new InventorySlotUnavailableException();
		}

		IReadOnlyList<InventoryOperationItemChange> changes = GetEquippedItem() is null
			? [MoveItemTo(this, sourceSlot, EquippedItemSlot)]
			: SwapItemsWith(this, sourceSlot, EquippedItemSlot);
		EquippedItemReturnSlot = sourceSlot;
		return changes;
	}

	/// <summary>Знімає предмет і повертає у початковий слот або в першу вільну кишеню.</summary>
	public InventoryOperationItemChange UnequipEquippedItem()
	{
		if (GetEquippedItem() is not IEquippableInventoryItem)
		{
			throw new InventorySlotUnavailableException();
		}

		var destinationSlot = EquippedItemReturnSlot is { } returnSlot && GetItem(returnSlot) is null
			? returnSlot
			: GetFreePocketSlot();
		InventoryOperationItemChange change = MoveItemTo(this, EquippedItemSlot, destinationSlot);
		EquippedItemReturnSlot = null;
		return change;
	}

	/// <summary>Повертає вдягнену лінзу або <see langword="null"/>.</summary>
	public Lens? GetLens()
	{
		return GetItem(LensSlot) as Lens;
	}

	/// <summary>Екіпірує аутфіт із кишені, поклавши попередній активний аутфіт на його місце.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipOutfitFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not ClothingOutfit outfit)
		{
			throw new InventorySlotUnavailableException();
		}
		if (!outfit.Gender.IsCompatibleWith(Gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		return SwapItemsWith(this, pocketSlot, OutfitSlot);
	}

	/// <summary>Екіпірує рюкзак із кишені, поклавши попередній рюкзак на його місце.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipBackpackFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not ClothingBackpack backpack)
		{
			throw new InventorySlotUnavailableException();
		}
		if (!backpack.Gender.IsCompatibleWith(Gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		return GetBackpack() is null
			? [MoveItemTo(this, pocketSlot, BackpackSlot)]
			: SwapItemsWith(this, pocketSlot, BackpackSlot);
	}

	/// <summary>Вдягає лінзу з кишені, повертаючи попередню лінзу в цю кишеню.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipLensFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not Lens)
		{
			throw new InventorySlotUnavailableException();
		}

		return GetLens() is null
			? [MoveItemTo(this, pocketSlot, LensSlot)]
			: SwapItemsWith(this, pocketSlot, LensSlot);
	}

	/// <summary>Знімає лінзу й кладе її у першу вільну кишеню.</summary>
	public InventoryOperationItemChange UnequipLensToPocket()
	{
		if (GetLens() is null)
		{
			throw new InventorySlotUnavailableException();
		}

		return MoveItemTo(this, LensSlot, GetFreePocketSlot());
	}

	/// <summary>Повертає перший вільний слот кишені.</summary>
	public int GetFreePocketSlot()
	{
		for (var slot = FirstPocketSlot; slot <= LastPocketSlot; slot++)
		{
			if (GetItem(slot) is null)
			{
				return slot;
			}
		}

		throw new InventoryFullException();
	}

	/// <summary>
	/// Створює персонажа у початковому стані.
	/// </summary>
	public static (Character Character, InventoryOperationItemChange OutfitChange) Create(
		CharacterName name,
		CharacterGender gender,
		ClothingOutfit outfit,
		DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		Character character = new(
			Guid.NewGuid(),
			0,
			equippedItemReturnSlot: null,
			name,
			CharacterDateOfBirth.DefaultFor(DateOnly.FromDateTime(now.UtcDateTime)),
			gender,
			CharacterStatus.Creating,
			CharacterPosition.Default,
			CharacterAppearances.DefaultFor(gender),
			new Dictionary<string, JsonElement>(StringComparer.Ordinal)
			{
				[CreationPositionSettingName] = JsonSerializer.SerializeToElement(CharacterPosition.Default),
			},
			now,
			now);
		InventoryOperationItemChange outfitChange = character.PlaceItem(OutfitSlot, outfit);
		return (character, outfitChange);
	}

	/// <summary>
	/// Відновлює персонажа зі збережених даних.
	/// </summary>
	internal static Character Restore(
		Guid id,
		long inventoryRevision,
		int? equippedItemReturnSlot,
		CharacterName name,
		CharacterDateOfBirth dateOfBirth,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		Dictionary<string, JsonElement> settings,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		CharacterVitalState? vitalState = null,
		long stateObservedAt = 0, long positionObservedAt = 0)
	{
		return new Character(
			id,
			inventoryRevision,
			equippedItemReturnSlot,
			name,
			dateOfBirth,
			gender,
			status,
			position,
			appearances,
			settings,
			createdAt,
			updatedAt)
		{ VitalState = vitalState ?? CharacterVitalState.Healthy, StateObservedAt = stateObservedAt, PositionObservedAt = positionObservedAt };
	}

	/// <summary>
	/// Змінює стать персонажа під час його створення та оновлює дефолтне ім’я.
	/// </summary>
	public void ChangeGender(CharacterGender gender, DateTimeOffset now)
	{
		if (Status != CharacterStatus.Creating)
		{
			throw new CharacterGenderChangeNotAllowedException();
		}

		if (!Enum.IsDefined(gender))
		{
			throw new CharacterGenderInvalidException();
		}

		if (Gender == gender)
		{
			return;
		}

		if (!GetOutfit().Gender.IsCompatibleWith(gender))
		{
			throw new CharacterOutfitGenderInvalidException();
		}

		Gender = gender;
		Name = CharacterName.DefaultFor(gender);
		Appearances = CharacterAppearances.DefaultFor(gender);

		UpdatedAt = now;
	}

	/// <summary>
	/// Застосовує новий набір параметрів зовнішності.
	/// </summary>
	public void ChangeAppearances(CharacterAppearances appearances, DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(appearances);
		if (Appearances == appearances)
		{
			return;
		}

		Appearances = appearances;
		UpdatedAt = now;
	}

	/// <summary>
	/// Змінює ім’я персонажа.
	/// </summary>
	public void Rename(CharacterName name, DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(name);
		Name = name;
		UpdatedAt = now;
	}

	/// <summary>
	/// Змінює дату народження персонажа.
	/// </summary>
	public void ChangeDateOfBirth(CharacterDateOfBirth dateOfBirth, DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(dateOfBirth);

		if (DateOfBirth == dateOfBirth)
		{
			return;
		}

		DateOfBirth = dateOfBirth;
		UpdatedAt = now;
	}

	/// <summary>
	/// Змінює позицію персонажа у світі.
	/// </summary>
	public void UpdatePosition(CharacterPosition position, DateTimeOffset now)
	{
		Position = position;
		HasPositionChanges = true;
		UpdatedAt = now;
	}

	internal bool HasPositionChanges { get; private set; }

	internal void AcceptPositionChanges(CharacterPosition savedPosition)
	{
		if (Position == savedPosition)
		{
			HasPositionChanges = false;
		}
	}

	/// <summary>
	/// Повертає персонажа до редактора без зміни його речей і стану.
	/// </summary>
	public void ReopenCreation(DateTimeOffset now)
	{
		if (Status == CharacterStatus.Creating)
		{
			return;
		}

		Status = CharacterStatus.Creating;
		UpdatedAt = now;
	}

	/// <summary>Завершує початкове створення персонажа.</summary>
	public void CompleteCreation(DateTimeOffset now)
	{
		if (Status == CharacterStatus.Ready)
		{
			return;
		}

		Status = CharacterStatus.Ready;
		UpdatedAt = now;
	}

	/// <inheritdoc />
	protected override int? MaximumSlotCount => LastPocketSlot;

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		if (item is ClothingBackpack
			&& Items.Any(entry => entry.Value is ClothingBackpack && !ReferenceEquals(entry.Value, item)))
		{
			return false;
		}

		return slot switch
		{
			OutfitSlot => item is ClothingOutfit outfit && outfit.Gender.IsCompatibleWith(Gender),
			BackpackSlot => item is ClothingBackpack backpack && backpack.Gender.IsCompatibleWith(Gender),
			>= FirstPocketSlot and <= LastPocketSlot => item is not Character
				&& (item is not ClothingOutfit outfit || outfit.Gender.IsCompatibleWith(Gender))
				&& (item is not ClothingBackpack backpack || backpack.Gender.IsCompatibleWith(Gender)),
			>= HotSlot1 and <= HotSlot5 => item is IUsableInventoryItem,
			EquippedItemSlot => item is IEquippableInventoryItem,
			LensSlot => item is Lens,
			_ => false
		};
	}

	private static bool IsEquippedItemSourceSlot(int slot)
	{
		return slot is (>= FirstPocketSlot and <= LastPocketSlot)
			or (>= HotSlot1 and <= HotSlot5);
	}

	/// <inheritdoc />
	protected override void EnsureCanRemoveItem(int slot, InventoryItem item)
	{
		if (slot == OutfitSlot)
		{
			throw new InventorySlotUnavailableException();
		}

		base.EnsureCanRemoveItem(slot, item);
	}

	/// <inheritdoc />
	protected override void EnsureCanReplaceItem(int slot, InventoryItem item, InventoryItem replacement)
	{
		if (slot == OutfitSlot)
		{
			if (replacement is not ClothingOutfit)
			{
				throw new InventorySlotUnavailableException();
			}

			return;
		}

		base.EnsureCanReplaceItem(slot, item, replacement);
	}
}
