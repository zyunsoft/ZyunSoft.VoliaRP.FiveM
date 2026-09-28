
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename;

/// <summary>
/// Параметри перейменування персонажа.
/// </summary>
public sealed record CharacterRenameParameters(
	ItemInstanceId CharacterId,
	CharacterName Name);
