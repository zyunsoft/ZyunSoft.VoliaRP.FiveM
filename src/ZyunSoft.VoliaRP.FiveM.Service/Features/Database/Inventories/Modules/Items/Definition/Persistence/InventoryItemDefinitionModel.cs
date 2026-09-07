using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Persistence;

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

	public required int MaxStackQuantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryItemDefinition ToDomain()
	{
		return new InventoryItemDefinition(
			new InventoryItemDefinitionId(Id),
			Code,
			Type,
			UnitWeightGrams,
			IsStackable,
			MaxStackQuantity,
			CreatedAt,
			UpdatedAt);
	}

	internal static InventoryItemDefinitionModel FromDomain(InventoryItemDefinition definition)
	{
		ArgumentNullException.ThrowIfNull(definition);

		return new InventoryItemDefinitionModel
		{
			Id = definition.Id
				?.Value
				?? throw new InvalidOperationException("Persistence-модель визначення предмета потребує ідентифікатор."),
			Code = definition.Code,
			Type = definition.Type,
			UnitWeightGrams = definition.UnitWeightGrams,
			IsStackable = definition.IsStackable,
			MaxStackQuantity = definition.MaxStackQuantity,
			CreatedAt = definition.CreatedAt,
			UpdatedAt = definition.UpdatedAt
		};
	}
}
