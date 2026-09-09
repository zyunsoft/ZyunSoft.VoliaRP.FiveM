using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

/// <summary>
/// Параметри створення екземпляра предмета.
/// </summary>
public sealed record InventoryCreateItemParameters(
	Inventory Inventory,
	string DefinitionCode,
	int Quantity,
	InventoryOperationSourceType SourceType,
	long SourceId,
	InventoryOperationActorType ActorType,
	long ActorId);
