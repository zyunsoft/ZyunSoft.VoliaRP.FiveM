namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

/// <summary>
/// Рядок визначення предмета у persistence-рівні.
/// </summary>
internal sealed class InventoryItemDefinitionModel
{
	public required long Id { get; init; }

	public required string Code { get; init; }

	public required short Type { get; init; }

	public required long UnitWeightGrams { get; init; }

	public required bool IsStackable { get; init; }

	public required long MaxStackQuantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryItemDefinition ToDomain()
	{
		return new InventoryItemDefinition(
			new InventoryItemDefinitionId(Id),
			Code,
			new InventoryItemType(Type),
			UnitWeightGrams,
			IsStackable,
			MaxStackQuantity,
			CreatedAt,
			UpdatedAt);
	}
}
