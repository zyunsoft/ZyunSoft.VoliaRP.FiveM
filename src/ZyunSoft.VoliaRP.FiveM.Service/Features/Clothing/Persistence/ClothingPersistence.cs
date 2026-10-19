using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Persistence;

/// <summary>PostgreSQL-збереження типу та Lua-коду предметів одягу.</summary>
internal sealed class ClothingPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: InventoryPersistenceBase(dataSource, transaction), IClothingRepository
{
	private const string FindSql = """
		SELECT
			clothing.item_id AS Id,
			clothing_template.clothing_type AS Type,
			clothing_template.gender AS Gender,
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
			clothing.gender AS Gender,
			template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize
		FROM clothing_item_templates AS clothing
		INNER JOIN inventory_item_templates AS template ON template.code = clothing.code
		WHERE clothing.code = @Code;
		""";

	public async Task<Clothing?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default)
	{
		ClothingPersistenceModel? model = await QuerySingleOrDefaultAsync<ClothingPersistenceModel>(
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

	public async Task<ClothingDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		ClothingDefinitionPersistenceModel? model = await QuerySingleOrDefaultAsync<ClothingDefinitionPersistenceModel>(
			FindDefinitionSql,
			new { Code = code.Value },
			cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(Clothing item, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		return ExecuteAsync(SaveSql, ClothingPersistenceModel.FromDomain(item), cancellationToken);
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

	private sealed class ClothingDefinitionPersistenceModel
	{
		public short Type { get; init; }
		public short Gender { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }

		public ClothingDefinition ToDomain()
		{
			InventoryItemTemplate inventoryTemplate = new(
				new CatalogCode(Code),
				new InventoryWeight(WeightGrams),
				MaximumStackSize);
			return new ClothingDefinition(inventoryTemplate, (ClothingType)Type, ClothingGender.From(Gender));
		}
	}

	private sealed class ClothingPersistenceModel
	{
		public Guid Id { get; init; }
		public short Type { get; init; }
		public short Gender { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int Quantity { get; init; }

		public Clothing ToDomain()
		{
			InventoryItemTemplate inventoryTemplate = new(
				new CatalogCode(Code),
				new InventoryWeight(WeightGrams),
				MaximumStackSize);
			return new Clothing(
				Id,
				new ClothingDefinition(inventoryTemplate, (ClothingType)Type, ClothingGender.From(Gender)),
				Quantity);
		}

		public static ClothingPersistenceModel FromDomain(Clothing item)
		{
			ArgumentNullException.ThrowIfNull(item);
			return new ClothingPersistenceModel
			{
				Id = item.Id,
				Code = item.Code.Value
			};
		}
	}
}
