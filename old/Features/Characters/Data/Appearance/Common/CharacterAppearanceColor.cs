using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;

/// <summary>
/// Індекс кольору палітри, яку визначає компонент зовнішності GTA.
/// Сам індекс не задає RGB-колір: однакові індекси різних палітр можуть відповідати різним кольорам.
/// </summary>
public readonly record struct CharacterAppearanceColor
{
	/// <summary>Найменший підтримуваний індекс палітри.</summary>
	public const short MinValue = 0;

	/// <summary>Найбільший підтримуваний індекс палітри.</summary>
	public const short MaxValue = 63;

	/// <summary>
	/// Створює індекс кольору.
	/// </summary>
	[JsonConstructor]
	public CharacterAppearanceColor(short value)
	{
		if (value is < MinValue or > MaxValue)
		{
			throw new CharacterAppearanceValueInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числовий індекс кольору.
	/// </summary>
	public short Value { get; }
}
