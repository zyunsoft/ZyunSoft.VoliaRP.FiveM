using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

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
	public static Character CreateDraft(ItemInstanceId itemInstanceId)
	{
		return new Character(itemInstanceId, CharacterData.CreateDraft(DateTimeOffset.UtcNow));
	}

	public ItemInstanceId ItemInstanceId { get; }

	public CharacterData Data { get; }
}
