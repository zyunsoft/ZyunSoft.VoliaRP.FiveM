using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Create;

/// <summary>
/// Параметри створення персонажа в інвентарі користувача.
/// </summary>
public sealed record UserCharacterCreateParameters(
	UserId UserId,
	CharacterName Name,
	CharacterGender Gender,
	InventorySlot Slot);
