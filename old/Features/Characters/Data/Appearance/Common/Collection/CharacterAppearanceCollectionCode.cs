using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;

/// <summary>
/// Код колекції компонента зовнішності GTA.
/// </summary>
public readonly record struct CharacterAppearanceCollectionCode
{
	/// <summary>
	/// Базова колекція моделей, вбудована в GTA.
	/// </summary>
	public static CharacterAppearanceCollectionCode BaseGame { get; } = new(string.Empty);

	/// <summary>
	/// Створює код колекції.
	/// </summary>
	[JsonConstructor]
	public CharacterAppearanceCollectionCode(string value)
	{
		if (value is null
			|| (value.Length > 0 && string.IsNullOrWhiteSpace(value))
			|| value.Length > 100)
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		Value = value.Trim();
	}

	/// <summary>
	/// Код колекції GTA. Порожній рядок позначає базову колекцію гри.
	/// </summary>
	public string Value { get; }
}
