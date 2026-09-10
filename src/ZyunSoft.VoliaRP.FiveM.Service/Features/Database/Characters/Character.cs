using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.Identity;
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
	public static Character CreateDraft(
		ItemInstanceId itemInstanceId,
		CharacterGender gender = CharacterGender.Male)
	{
		return new Character(
			itemInstanceId,
			CharacterData.CreateDraft(DateTimeOffset.UtcNow, gender));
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

		if (Data.Identity.Gender == gender)
		{
			return;
		}

		Data = Data with
		{
			Identity = Data.Identity with { Gender = gender },
			UpdatedAt = DateTimeOffset.UtcNow
		};
	}

	public ItemInstanceId ItemInstanceId { get; }

	public CharacterData Data { get; private set; }
}
