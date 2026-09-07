using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence;

/// <summary>
/// Рядок розміщення предмета в persistence-рівні.
/// </summary>
internal sealed class InventoryContentModel
{
	public required long InventoryItemInstanceId { get; init; }

	public required int SlotIndex { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryContent ToDomain()
	{
		return new InventoryContent(
			new InventoryItemInstanceId(InventoryItemInstanceId),
			SlotIndex,
			CreatedAt,
			UpdatedAt);
	}

	internal static InventoryContentModel FromDomain(InventoryContent content)
	{
		ArgumentNullException.ThrowIfNull(content);

		return new InventoryContentModel
		{
			InventoryItemInstanceId = content.InventoryItemInstanceId.Value,
			SlotIndex = content.SlotIndex,
			CreatedAt = content.CreatedAt,
			UpdatedAt = content.UpdatedAt
		};
	}
}
