using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;

/// <summary>
/// Дані для створення персонажа у визначеній позиції користувача.
/// </summary>
public sealed record CharacterCreateParameters(
	UserId UserId,
	CharacterSlot Slot,
	CharacterGender Gender);
