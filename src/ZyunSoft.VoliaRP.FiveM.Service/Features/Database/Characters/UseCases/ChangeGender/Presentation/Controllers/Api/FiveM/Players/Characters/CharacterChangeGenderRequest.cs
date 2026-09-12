using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ChangeGender.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Запит зміни статі персонажа.
/// </summary>
public sealed class CharacterChangeGenderRequest
{
	public CharacterGender Gender { get; init; }
}
