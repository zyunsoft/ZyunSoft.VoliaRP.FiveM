using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdatePosition;

/// <summary>
/// Параметри оновлення поточної позиції персонажа.
/// </summary>
public sealed record CharacterUpdatePositionParameters(
	ItemInstanceId CharacterId,
	CharacterPosition Position);
