using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;

/// <summary>
/// Дані для створення персонажа у визначеному слоті користувача.
/// </summary>
public sealed record CharacterCreateParameters(
	User User,
	int Slot,
	CharacterGender Gender);
