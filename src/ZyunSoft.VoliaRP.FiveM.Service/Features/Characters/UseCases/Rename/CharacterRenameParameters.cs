
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename;

/// <summary>
/// Параметри перейменування персонажа.
/// </summary>
public sealed record CharacterRenameParameters(
	Character Character,
	CharacterName Name);
