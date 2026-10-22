using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Presentation;

/// <summary>Поточна зовнішність та явно підтверджені ім’я і прізвище.</summary>
public sealed record CharacterCreationCompleteRequest(Guid OperationId, CharacterGender Gender, CharacterAppearanceModel Appearance, string FirstName, string LastName, DateOnly DateOfBirth, string? StarterOutfitCode = null);
