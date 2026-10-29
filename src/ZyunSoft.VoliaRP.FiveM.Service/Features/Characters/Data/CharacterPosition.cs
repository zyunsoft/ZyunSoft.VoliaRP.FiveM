using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Позиція персонажа у світі FiveM.
/// </summary>
public readonly record struct CharacterPosition
{
	/// <summary>
	/// Створює позицію та напрямок персонажа.
	/// </summary>
	[JsonConstructor]
	public CharacterPosition(double x, double y, double z, double heading)
	{
		if (!double.IsFinite(x)
			|| !double.IsFinite(y)
			|| !double.IsFinite(z)
			|| !double.IsFinite(heading)
			|| heading < 0
			|| heading >= 360)
		{
			throw new CharacterPositionInvalidException();
		}

		X = x;
		Y = y;
		Z = z;
		Heading = heading;
	}

	/// <summary>
	/// Початкова позиція персонажа у вступній локації.
	/// </summary>
	public static CharacterPosition Default => new(-1037.71, -2737.46, 20.17, 329.0);

	/// <summary>
	/// Координата X.
	/// </summary>
	public double X { get; }

	/// <summary>
	/// Координата Y.
	/// </summary>
	public double Y { get; }

	/// <summary>
	/// Координата Z.
	/// </summary>
	public double Z { get; }

	/// <summary>
	/// Напрямок у градусах.
	/// </summary>
	public double Heading { get; }
}
