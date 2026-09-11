using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Запит зміни статі персонажа.
/// </summary>
public sealed class CharacterChangeRequest
{
	public CharacterGender Gender { get; init; }
}
