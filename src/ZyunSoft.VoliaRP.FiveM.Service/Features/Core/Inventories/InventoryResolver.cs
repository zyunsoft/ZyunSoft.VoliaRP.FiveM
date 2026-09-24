using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Завантажує інвентарь із блокуванням і створює його за потреби.
/// </summary>
public sealed class InventoryResolver(InventoryRepository inventoryRepository)
{
	public async Task<Inventory> ResolveAsync(
		InventoryId id,
		bool createIfMissing,
		CancellationToken cancellationToken = default)
	{
		try
		{
			return await inventoryRepository.GetForUpdateAsync(id, cancellationToken);
		}
		catch (InventoryRequiredException) when (createIfMissing)
		{
			InventoryTemplate template = await inventoryRepository.GetTemplateAsync(
				id,
				cancellationToken);

			try
			{
				return await inventoryRepository.GetForUpdateAsync(id, cancellationToken);
			}
			catch (InventoryRequiredException)
			{
				// Шаблон заблокований до завершення створення, тому після повторної
				// перевірки інший паралельний запит уже не зможе перетерти інвентарь.
			}

			return await inventoryRepository.SaveAsync(
				Inventory.Create(id, template),
				cancellationToken);
		}
	}
}
