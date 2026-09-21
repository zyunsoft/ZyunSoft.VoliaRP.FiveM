using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Поточна позиція персонажа у світі FiveM.
/// </summary>
public readonly record struct CharacterPosition
{
	public CharacterPosition(
		double x,
		double y,
		double z,
		double heading)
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

	public static CharacterPosition Default => new(-1037.71, -2737.46, 20.17, 329.0);

	public double X { get; }

	public double Y { get; }

	public double Z { get; }

	public double Heading { get; }
}
