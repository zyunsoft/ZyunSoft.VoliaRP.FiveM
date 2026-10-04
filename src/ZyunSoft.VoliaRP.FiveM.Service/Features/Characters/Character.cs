using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Агрегат персонажа з ідентичністю «користувач + позиція».
/// </summary>
public sealed class Character
{
	private Character(
		UserId userId,
		CharacterSlot slot,
		CharacterName name,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		ArgumentNullException.ThrowIfNull(userId);
		ArgumentNullException.ThrowIfNull(slot);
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

		UserId = userId;
		Slot = slot;
		Inventory = new CharacterInventory(userId, slot);
		Name = name;
		Gender = gender;
		Status = status;
		Position = position;
		Appearances = appearances;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
	}

	/// <summary>
	/// Ідентифікатор користувача-власника персонажа.
	/// </summary>
	public UserId UserId { get; }

	/// <summary>
	/// Позиція персонажа у списку користувача.
	/// </summary>
	public CharacterSlot Slot { get; }

	/// <summary>
	/// Єдиний інвентар персонажа з комплектом одягу та кишенями.
	/// </summary>
	public CharacterInventory Inventory { get; }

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

	/// <summary>
	/// Створює персонажа у початковому стані.
	/// </summary>
	public static Character Create(
		UserId userId,
		CharacterSlot slot,
		CharacterName name,
		CharacterGender gender,
		DateTimeOffset now)
	{
		return new Character(
			userId,
			slot,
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
		UserId userId,
		CharacterSlot slot,
		CharacterName name,
		CharacterGender gender,
		CharacterStatus status,
		CharacterPosition position,
		CharacterAppearances appearances,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		return new Character(
			userId,
			slot,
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
}
