using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence;

/// <summary>PostgreSQL-збереження назви аутфіта та його інвентаря.</summary>
internal sealed class ClothingOutfitPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	IClothingRepository clothingRepository)
	: InventoryPersistenceBase(dataSource, transaction), IClothingOutfitRepository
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

	public async Task<ClothingOutfit?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default)
	{
		ClothingOutfitPersistenceModel? model = await QuerySingleOrDefaultAsync<ClothingOutfitPersistenceModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}

		ClothingOutfit outfit = model.ToDomain();
		await LoadInventoryTreeAsync(
			outfit,
			async (itemId, quantity, token) => await clothingRepository.FindByIdAsync(itemId, quantity, token)
				?? throw new InvalidOperationException($"Предмет одягу {itemId} не знайдений."),
			cancellationToken);
		return outfit;
	}

	public Task SaveAsync(ClothingOutfit outfit, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return ExecuteAsync(SaveSql, ClothingOutfitPersistenceModel.FromDomain(outfit), cancellationToken);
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

	private sealed class ClothingOutfitPersistenceModel
	{
		public Guid Id { get; init; }
		public string Name { get; init; } = string.Empty;

		internal ClothingOutfit ToDomain()
		{
			return new ClothingOutfit(Id, new ClothingOutfitName(Name));
		}

		internal static ClothingOutfitPersistenceModel FromDomain(ClothingOutfit outfit)
		{
			ArgumentNullException.ThrowIfNull(outfit);
			return new ClothingOutfitPersistenceModel { Id = outfit.Id, Name = outfit.Name.Value };
		}
	}
}
