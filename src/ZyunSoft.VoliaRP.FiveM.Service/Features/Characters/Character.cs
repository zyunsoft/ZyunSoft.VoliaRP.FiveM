using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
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
	public const int FirstPocketSlot = 2;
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
	public Outfit? GetOutfit()
	{
		return GetItem(OutfitSlot) as Outfit;
	}

	/// <summary>Розміщує аутфіт у слоті активного комплекту.</summary>
	public InventoryOperationItemChange SetOutfit(Outfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return PlaceItem(OutfitSlot, outfit);
	}

	/// <summary>Екіпірує аутфіт із кишені, поклавши попередній активний аутфіт на його місце.</summary>
	public IReadOnlyList<InventoryOperationItemChange> EquipOutfitFromPocket(int pocketSlot)
	{
		if (pocketSlot is < FirstPocketSlot or > LastPocketSlot || GetItem(pocketSlot) is not Outfit)
		{
			throw new InventorySlotUnavailableException();
		}

		return GetOutfit() is null
			? [MoveItemTo(this, pocketSlot, OutfitSlot)]
			: SwapItemsWith(this, pocketSlot, OutfitSlot);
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
		return slot == OutfitSlot
			? item is Outfit
			: slot is >= FirstPocketSlot and <= LastPocketSlot;
	}
}
