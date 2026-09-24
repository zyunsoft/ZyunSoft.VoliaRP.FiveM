using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;

/// <summary>
/// Параметри зміни предмета зовнішності персонажа.
/// </summary>
public sealed record CharacterAppearanceItemApplyParameters(
	ItemInstanceId CharacterId,
	InventoryOperationContext OperationContext,
	bool SaveHistory);
