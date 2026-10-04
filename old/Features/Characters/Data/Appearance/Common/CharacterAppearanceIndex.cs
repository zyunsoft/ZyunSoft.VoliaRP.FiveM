using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;

/// <summary>
/// Невід’ємний індекс компонента зовнішності GTA.
/// </summary>
public readonly record struct CharacterAppearanceIndex
{
	/// <summary>
	/// Створює індекс компонента.
	/// </summary>
	[JsonConstructor]
	public CharacterAppearanceIndex(int value)
	{
		if (value < 0)
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Значення індексу.
	/// </summary>
	public int Value { get; }
}
