using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender;

/// <summary>
/// Параметри зміни статі персонажа під час його створення.
/// </summary>
public sealed record CharacterChangeGenderParameters(
	ItemInstanceId CharacterId,
	CharacterGender Gender);
