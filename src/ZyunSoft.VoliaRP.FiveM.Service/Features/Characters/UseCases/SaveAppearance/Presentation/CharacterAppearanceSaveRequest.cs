using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance.Presentation;

/// <summary>Поточні параметри зовнішності та стать, для якої їх налаштовано.</summary>
public sealed record CharacterAppearanceSaveRequest(CharacterGender Gender, CharacterAppearanceModel Appearance);
