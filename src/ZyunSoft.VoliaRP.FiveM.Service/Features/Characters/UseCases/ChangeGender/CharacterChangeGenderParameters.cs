using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender;

/// <summary>
/// Параметри зміни статі персонажа під час його створення.
/// </summary>
public sealed record CharacterChangeGenderParameters(
	Character Character,
	CharacterGender Gender);
