using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Models;

/// <summary>
/// Рядок конкретного інвентаря у persistence-рівні.
/// </summary>
internal sealed class InventoryRecordModel
{
	public required short OwnerType { get; init; }

	public required long OwnerId { get; init; }

	public required short Type { get; init; }

	public required long CurrentWeightGrams { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal static InventoryRecordModel FromDomain(InventoryId id, InventoryData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		return new InventoryRecordModel
		{
			OwnerType = (short)id.OwnerType,
			OwnerId = id.OwnerId,
			Type = (short)id.Type,
			CurrentWeightGrams = data.CurrentWeightGrams,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
