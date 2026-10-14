using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;

/// <summary>
/// Код кольору очей персонажа.
/// </summary>
public readonly record struct EyeColorCode
{
	/// <summary>Найбільший підтримуваний код кольору очей.</summary>
	public const short MaximumCode = 31;

	/// <summary>
	/// Створює код кольору очей та перевіряє його межі.
	/// </summary>
	/// <param name="value">Код від 0 до 31.</param>
	/// <exception cref="EyeColorCodeInvalidException">Код кольору очей виходить за допустимі межі.</exception>
	public EyeColorCode(short value)
	{
		if (value is < 0 or > MaximumCode)
		{
			throw new EyeColorCodeInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірений код кольору очей.</summary>
	public short Value { get; }
}
