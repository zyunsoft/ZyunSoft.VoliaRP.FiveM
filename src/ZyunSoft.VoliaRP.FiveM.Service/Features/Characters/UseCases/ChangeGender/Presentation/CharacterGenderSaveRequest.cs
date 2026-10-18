using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Presentation;

/// <summary>Параметри запиту gender персонажа.</summary>
public sealed record CharacterGenderSaveRequest(CharacterGender Gender);
