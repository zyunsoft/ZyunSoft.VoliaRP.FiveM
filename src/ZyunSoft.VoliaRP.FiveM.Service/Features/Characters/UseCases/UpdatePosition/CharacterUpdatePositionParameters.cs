using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdatePosition;

/// <summary>
/// Параметри оновлення поточної позиції персонажа.
/// </summary>
public sealed record CharacterUpdatePositionParameters(
	Character Character,
	CharacterPosition Position);
