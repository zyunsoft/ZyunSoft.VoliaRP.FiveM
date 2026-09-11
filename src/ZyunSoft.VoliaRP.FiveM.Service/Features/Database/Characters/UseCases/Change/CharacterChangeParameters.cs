using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change;

/// <summary>
/// Параметри зміни статі персонажа під час його створення.
/// </summary>
public sealed record CharacterChangeParameters(
	Character Character,
	CharacterGender Gender);
