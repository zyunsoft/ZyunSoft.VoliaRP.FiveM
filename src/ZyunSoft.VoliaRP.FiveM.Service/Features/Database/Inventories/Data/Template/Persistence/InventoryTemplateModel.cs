using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence;

/// <summary>
/// Рядок шаблону інвентаря у persistence-рівні.
/// </summary>
internal sealed class InventoryTemplateModel
{
	public required short OwnerType { get; init; }

	public required short Type { get; init; }

	public int? SlotCount { get; init; }

	public long? MaxWeightGrams { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryTemplate ToDomain()
	{
		return new InventoryTemplate(
			(InventoryOwnerType)OwnerType,
			(InventoryType)Type,
			SlotCount,
			MaxWeightGrams,
			CreatedAt,
			UpdatedAt);
	}

	internal static InventoryTemplateModel FromDomain(InventoryTemplate template)
	{
		ArgumentNullException.ThrowIfNull(template);

		return new InventoryTemplateModel
		{
			OwnerType = (short)template.OwnerType,
			Type = (short)template.Type,
			SlotCount = template.SlotCount,
			MaxWeightGrams = template.MaxWeightGrams,
			CreatedAt = template.CreatedAt,
			UpdatedAt = template.UpdatedAt
		};
	}
}
