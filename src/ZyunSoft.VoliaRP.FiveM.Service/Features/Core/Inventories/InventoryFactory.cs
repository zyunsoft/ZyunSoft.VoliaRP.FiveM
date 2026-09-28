using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Створює конкретний тип інвентаря за його збереженою ідентичністю.
/// </summary>
public sealed class InventoryFactory(IOptions<InventoryTypeOptions> options)
{
	public Inventory Create(InventoryId id, InventoryTemplate template)
	{
		ArgumentNullException.ThrowIfNull(template);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return Create(id, new InventoryData(template, 0, [], now, now));
	}

	public Inventory Create(InventoryId id, InventoryData data)
	{
		ArgumentNullException.ThrowIfNull(data);
		return options.Value.Create(id, data);
	}
}
