using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence;

/// <summary>PostgreSQL-збереження типу та Lua-коду предметів одягу.</summary>
internal sealed class ClothingItemPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: InventoryPersistenceBase(dataSource, transaction), IClothingItemRepository
{
	private const string FindSql = """
		SELECT
			clothing.item_id AS Id,
			clothing_template.clothing_type AS Type,
			clothing.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			items.quantity AS Quantity
		FROM clothing_items AS clothing
		INNER JOIN inventory_items AS items ON items.id = clothing.item_id
		INNER JOIN inventory_item_templates AS template ON template.code = clothing.code
		INNER JOIN clothing_item_templates AS clothing_template ON clothing_template.code = clothing.code
		WHERE clothing.item_id = @Id;
		""";

	private const string SaveSql = """
		INSERT INTO clothing_items (item_id, code)
		VALUES (@Id, @Code)
		ON CONFLICT (item_id) DO UPDATE
		SET code = EXCLUDED.code
		WHERE clothing_items.code IS DISTINCT FROM EXCLUDED.code;
		""";

	private const string FindDefinitionSql = """
		SELECT
			clothing.clothing_type AS Type,
			template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize
		FROM clothing_item_templates AS clothing
		INNER JOIN inventory_item_templates AS template ON template.code = clothing.code
		WHERE clothing.code = @Code;
		""";

	public async Task<ClothingItem?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default)
	{
		ClothingItemPersistenceModel? model = await QuerySingleOrDefaultAsync<ClothingItemPersistenceModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}
		if (model.Quantity != quantity)
		{
			throw new InvalidOperationException($"Кількість предмета одягу {id} не відповідає інвентарю.");
		}

		return model.ToDomain();
	}

	public async Task<ClothingItemDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		ClothingItemDefinitionPersistenceModel? model = await QuerySingleOrDefaultAsync<ClothingItemDefinitionPersistenceModel>(
			FindDefinitionSql,
			new { Code = code.Value },
			cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(ClothingItem item, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		return ExecuteAsync(SaveSql, ClothingItemPersistenceModel.FromDomain(item), cancellationToken);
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

	private sealed class ClothingItemDefinitionPersistenceModel
	{
		public short Type { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }

		public ClothingItemDefinition ToDomain()
		{
			InventoryItemTemplate inventoryTemplate = new(
				new CatalogCode(Code),
				new InventoryWeight(WeightGrams),
				MaximumStackSize);
			return new ClothingItemDefinition(inventoryTemplate, (ClothingType)Type);
		}
	}

	private sealed class ClothingItemPersistenceModel
	{
		public Guid Id { get; init; }
		public short Type { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int Quantity { get; init; }

		public ClothingItem ToDomain()
		{
			InventoryItemTemplate inventoryTemplate = new(
				new CatalogCode(Code),
				new InventoryWeight(WeightGrams),
				MaximumStackSize);
			return new ClothingItem(
				Id,
				new ClothingItemDefinition(inventoryTemplate, (ClothingType)Type),
				Quantity);
		}

		public static ClothingItemPersistenceModel FromDomain(ClothingItem item)
		{
			ArgumentNullException.ThrowIfNull(item);
			return new ClothingItemPersistenceModel
			{
				Id = item.Id,
				Code = item.Code.Value
			};
		}
	}
}
