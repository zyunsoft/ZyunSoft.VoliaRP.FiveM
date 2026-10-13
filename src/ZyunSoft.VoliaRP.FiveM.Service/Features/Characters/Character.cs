using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Агрегат персонажа, який є предметом і водночас інвентарем.
/// </summary>
public sealed class Character : Inventory
{
	public const int OutfitSlot = 1;
	public const int BackpackSlot = 2;
	public const int FirstPocketSlot = 3;
	public const int PocketSlotCount = 10;
	public const int LastPocketSlot = FirstPocketSlot + PocketSlotCount - 1;

	private Character(
		Guid id,
		long inventoryRevision,
		CharacterName name,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
		: base(id, InventoryOwnerTypeCodes.Character, inventoryRevision)
	{
		ArgumentNullException.ThrowIfNull(name);
		ArgumentNullException.ThrowIfNull(appearances);

		if (!Enum.IsDefined(gender))
		{
			throw new CharacterGenderInvalidException();
		}

		if (!Enum.IsDefined(status))
		{
			throw new CharacterStatusInvalidException();
		}

		Name = name;
		Gender = gender;
		Status = status;
		Position = position;
		Appearances = appearances;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
	}

	/// <summary>
	/// Ім’я та прізвище персонажа.
	/// </summary>
	public CharacterName Name { get; private set; }

	/// <summary>
	/// Стать персонажа.
	/// </summary>
	public CharacterGender Gender { get; private set; }

	/// <summary>
	/// Стан життєвого циклу персонажа.
	/// </summary>
	public CharacterStatus Status { get; private set; }

	/// <summary>
	/// Остання збережена позиція персонажа у світі.
	/// </summary>
	public CharacterPosition Position { get; private set; }

	/// <summary>
	/// Явні параметри зовнішності персонажа.
	/// </summary>
	public CharacterAppearances Appearances { get; private set; }

	/// <summary>
	/// Час створення персонажа.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни персонажа.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; private set; }

	/// <summary>Повертає вдягнений аутфіт або <see langword="null"/>, якщо слот порожній.</summary>
	public ClothingOutfit? GetOutfit()
	{
		return GetItem(OutfitSlot) as ClothingOutfit;
	}

	/// <summary>Повертає вдягнений рюкзак або <see langword="null"/>, якщо слот порожній.</summary>
	public Backpack? GetBackpack()
	{
		return GetItem(BackpackSlot) as Backpack;
	}

	/// <summary>Розміщує аутфіт у слоті активного комплекту.</summary>
	public InventoryOperationItemChange SetOutfit(ClothingOutfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return PlaceItem(OutfitSlot, outfit);
	}

	/// <summary>Розміщує рюкзак у слоті спорядження персонажа.</summary>
	public InventoryOperationItemChange SetBackpack(Backpack backpack)
	{
		ArgumentNullException.ThrowIfNull(backpack);
		return PlaceItem(BackpackSlot, backpack);
	}

	/// <summary>Екіпірує аутфіт із кишені, поклавши попередній активний аутфіт на його місце.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipOutfitFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not ClothingOutfit)
		{
			throw new InventorySlotUnavailableException();
		}

		return GetOutfit() is null
			? [MoveItemTo(this, pocketSlot, OutfitSlot)]
			: SwapItemsWith(this, pocketSlot, OutfitSlot);
	}

	/// <summary>Екіпірує рюкзак із кишені, поклавши попередній рюкзак на його місце.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipBackpackFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not Backpack)
		{
			throw new InventorySlotUnavailableException();
		}

		return GetBackpack() is null
			? [MoveItemTo(this, pocketSlot, BackpackSlot)]
			: SwapItemsWith(this, pocketSlot, BackpackSlot);
	}

	/// <summary>Встановлює куплений предмет розширення з кишені, поглинаючи попередній рівень.</summary>
	public IReadOnlyList<InventoryOperationItemChange> InstallBackpackExpansionFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot
			|| GetItem(pocketSlot) is not BackpackExpansionItem
			|| GetBackpack() is not { } backpack)
		{
			throw new InventorySlotUnavailableException();
		}

		if (backpack.GetExpansionItem() is null)
		{
			return [MoveItemTo(backpack, pocketSlot, Backpack.ExpansionSlot)];
		}

		return backpack.ReplaceItemAndDestroy(this, Backpack.ExpansionSlot, pocketSlot);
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
	public static Character Create(
		CharacterName name,
		CharacterGender gender,
		DateTimeOffset now)
	{
		return new Character(
			Guid.NewGuid(),
			0,
			name,
			gender,
			CharacterStatus.Creating,
			CharacterPosition.Default,
			CharacterAppearances.DefaultFor(gender),
			now,
			now);
	}

	/// <summary>
	/// Відновлює персонажа зі збережених даних.
	/// </summary>
	internal static Character Restore(
		Guid id,
		long inventoryRevision,
		CharacterName name,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		return new Character(
			id,
			inventoryRevision,
			name,
			gender,
			status,
			position,
			appearances,
			createdAt,
			updatedAt);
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

		var hasDefaultName = Name == CharacterName.DefaultFor(Gender);
		Gender = gender;
		if (hasDefaultName)
		{
			Name = CharacterName.DefaultFor(gender);
		}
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
	/// Змінює позицію персонажа у світі.
	/// </summary>
	public void UpdatePosition(CharacterPosition position, DateTimeOffset now)
	{
		Position = position;
		UpdatedAt = now;
	}

	/// <summary>
	/// Завершує початкове створення персонажа.
	/// </summary>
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
		return slot switch
		{
			OutfitSlot => item is ClothingOutfit,
			BackpackSlot => item is Backpack,
			>= FirstPocketSlot and <= LastPocketSlot => true,
			_ => false
		};
	}
}
