using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.UpdatePosition.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Запит оновлення поточної позиції персонажа.
/// </summary>
public sealed class CharacterUpdatePositionRequest
{
	public double X { get; init; }

	public double Y { get; init; }

	public double Z { get; init; }

	public double Heading { get; init; }

	internal CharacterPosition ToDomain()
	{
		return new CharacterPosition(X, Y, Z, Heading);
	}
}
