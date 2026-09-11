using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;

/// <summary>
/// Typed-агрегат персонажа, який є розширенням inventory item instance.
/// </summary>
public sealed class Character
{
	internal Character(ItemInstanceId itemInstanceId, CharacterData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		ItemInstanceId = itemInstanceId;
		Data = data;
	}

	/// <summary>
	/// Створює порожнього персонажа в режимі створення.
	/// </summary>
	public static Character Create(
		ItemInstanceId itemInstanceId,
		CharacterGender gender = CharacterGender.Male)
	{
		return new Character(
			itemInstanceId,
			CharacterData.Create(DateTimeOffset.UtcNow, gender));
	}

	/// <summary>
	/// Змінює стать персонажа під час його створення.
	/// </summary>
	public void ChangeGender(CharacterGender gender)
	{
		if (Data.Status != CharacterStatus.Creating)
		{
			throw new CharacterGenderChangeNotAllowedException();
		}

		if (Data.Gender == gender)
		{
			return;
		}

		Data = Data with
		{
			Gender = gender,
			AppearanceSettings = CharacterAppearanceSettings.CreateDefault(gender),
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public void Rename(CharacterName name)
	{
		Data = Data with
		{
			Name = name,
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public void ApplyAppearanceSettings(CharacterAppearanceSettings appearanceSettings)
	{
		ArgumentNullException.ThrowIfNull(appearanceSettings);

		Data = Data with
		{
			AppearanceSettings = appearanceSettings,
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public ItemInstanceId ItemInstanceId { get; }

	public CharacterData Data { get; private set; }
}
