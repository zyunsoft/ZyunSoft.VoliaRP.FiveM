using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Завантажує інвентар із блокуванням і створює його за потреби.
/// </summary>
public sealed class InventoryResolver(
	InventoryRepository inventoryRepository,
	InventoryFactory inventoryFactory)
{
	public async Task<TInventory> ResolveAsync<TInventory>(
		InventoryId id,
		bool createIfMissing,
		CancellationToken cancellationToken = default)
		where TInventory : Inventory
	{
		Inventory inventory = await ResolveAsync(id, createIfMissing, cancellationToken);
		return inventory as TInventory
			?? throw new InvalidOperationException(
				$"Inventory {id} was loaded as {inventory.GetType().Name}, expected {typeof(TInventory).Name}.");
	}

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
				// перевірки інший паралельний запит уже не зможе перетерти інвентар.
			}

			return await inventoryRepository.SaveAsync(
				inventoryFactory.Create(id, template),
				cancellationToken);
		}
	}
}
