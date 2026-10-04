using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization;

/// <summary>
/// Зберігає незмінно налаштовувані параметри зовнішності конкретного персонажа.
/// </summary>
public sealed record CharacterAppearanceCustomization
{
	internal CharacterAppearanceCustomization(
		InventoryItemId characterId,
		CharacterAppearanceSettings settings,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		if (characterId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		ArgumentNullException.ThrowIfNull(settings);
		CharacterId = characterId;
		Settings = settings;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
	}

	/// <summary>
	/// Ідентифікатор персонажа-предмета.
	/// </summary>
	public InventoryItemId CharacterId { get; }

	/// <summary>
	/// Параметри пластики й незмінних рис зовнішності.
	/// </summary>
	public CharacterAppearanceSettings Settings { get; }

	/// <summary>
	/// Час створення налаштувань.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни налаштувань.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; }

	/// <summary>
	/// Створює початкові параметри зовнішності відповідно до статі персонажа.
	/// </summary>
	public static CharacterAppearanceCustomization Create(
		InventoryItemId characterId,
		CharacterGender gender,
		DateTimeOffset now)
	{
		return new CharacterAppearanceCustomization(
			characterId,
			CharacterAppearanceSettings.CreateDefault(gender),
			now,
			now);
	}

	/// <summary>
	/// Замінює налаштування зовнішності.
	/// </summary>
	public CharacterAppearanceCustomization ChangeSettings(
		CharacterAppearanceSettings settings,
		DateTimeOffset now)
	{
		ArgumentNullException.ThrowIfNull(settings);
		return new CharacterAppearanceCustomization(CharacterId, settings, CreatedAt, now);
	}
}
