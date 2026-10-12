using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Persistence;

/// <summary>PostgreSQL-збереження назви аутфіта та його інвентаря.</summary>
internal sealed class OutfitPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	IClothingItemRepository clothingItemRepository)
	: InventoryPersistenceBase(dataSource, transaction), IOutfitRepository
{
	private const string FindSql = """
		SELECT item_id AS Id, name AS Name
		FROM clothing_outfits
		WHERE item_id = @Id;
		""";

	private const string SaveSql = """
		INSERT INTO clothing_outfits (item_id, name)
		VALUES (@Id, @Name)
		ON CONFLICT (item_id) DO UPDATE
		SET name = EXCLUDED.name
		WHERE clothing_outfits.name IS DISTINCT FROM EXCLUDED.name;
		""";

	public async Task<Outfit?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default)
	{
		OutfitPersistenceModel? model = await QuerySingleOrDefaultAsync<OutfitPersistenceModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}

		Outfit outfit = model.ToDomain();
		await LoadInventoryTreeAsync(
			outfit,
			async (itemId, quantity, token) => await clothingItemRepository.FindByIdAsync(itemId, quantity, token)
				?? throw new InvalidOperationException($"Предмет одягу {itemId} не знайдений."),
			cancellationToken);
		return outfit;
	}

	public Task SaveAsync(Outfit outfit, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return ExecuteAsync(SaveSql, OutfitPersistenceModel.FromDomain(outfit), cancellationToken);
	}

	public Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		ArgumentNullException.ThrowIfNull(changes);
		return SaveInventoriesAndOperationAsync([inventory], context, changes, cancellationToken);
	}
}
