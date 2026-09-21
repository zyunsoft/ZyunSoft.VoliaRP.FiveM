using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;

/// <summary>
/// Отримує інвентарь із блокуванням і створює його за потреби.
/// </summary>
public sealed class InventoryResolveCommand(InventoryRepository inventoryRepository)
{
	public async Task<Inventory> ExecuteAsync(
		InventoryId id,
		bool createIfMissing,
		CancellationToken cancellationToken)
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
