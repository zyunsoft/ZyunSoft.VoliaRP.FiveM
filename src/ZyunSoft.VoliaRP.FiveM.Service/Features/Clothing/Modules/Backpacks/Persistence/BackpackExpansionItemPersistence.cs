using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Persistence;

/// <summary>PostgreSQL-збереження предметів розширення рюкзака.</summary>
internal sealed class BackpackExpansionItemPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: PostgreSqlPersistenceBase(dataSource, transaction), IBackpackExpansionItemRepository
{
	private const string FindSql = """
		SELECT expansion.item_id AS Id,
			expansion.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			expansion_template.required_slot_count AS RequiredSlotCount,
			expansion_template.resulting_slot_count AS ResultingSlotCount,
			expansion_template.price AS Price,
			items.quantity AS Quantity
		FROM backpack_expansion_items AS expansion
		INNER JOIN backpack_expansion_item_templates AS expansion_template ON expansion_template.code = expansion.code
		INNER JOIN inventory_item_templates AS template ON template.code = expansion.code
		INNER JOIN inventory_items AS items ON items.id = expansion.item_id
		WHERE expansion.item_id = @Id;
		""";

	private const string FindDefinitionSql = """
		SELECT template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			expansion_template.required_slot_count AS RequiredSlotCount,
			expansion_template.resulting_slot_count AS ResultingSlotCount,
			expansion_template.price AS Price
		FROM backpack_expansion_item_templates AS expansion_template
		INNER JOIN inventory_item_templates AS template ON template.code = expansion_template.code
		WHERE expansion_template.code = @Code;
		""";

	private const string SaveSql = """
		INSERT INTO backpack_expansion_items (item_id, code)
		VALUES (@Id, @Code)
		ON CONFLICT (item_id) DO UPDATE SET code = EXCLUDED.code
		WHERE backpack_expansion_items.code IS DISTINCT FROM EXCLUDED.code;
		""";

	public async Task<BackpackExpansionItem?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default)
	{
		BackpackExpansionItemPersistenceModel? model =
			await QuerySingleOrDefaultAsync<BackpackExpansionItemPersistenceModel>(
				FindSql,
				new { Id = id },
				cancellationToken);
		if (model is null)
		{
			return null;
		}
		if (model.Quantity != quantity)
		{
			throw new InvalidOperationException($"Кількість предмета розширення {id} не відповідає спільному запису інвентаря.");
		}

		return model.ToDomain();
	}

	public async Task<BackpackExpansionItemDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		BackpackExpansionItemDefinitionPersistenceModel? model =
			await QuerySingleOrDefaultAsync<BackpackExpansionItemDefinitionPersistenceModel>(
				FindDefinitionSql,
				new { Code = code.Value },
				cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(BackpackExpansionItem item, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		return ExecuteAsync(SaveSql, new { item.Id, Code = item.Code.Value }, cancellationToken);
	}

	private sealed class BackpackExpansionItemPersistenceModel
	{
		public Guid Id { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int RequiredSlotCount { get; init; }
		public int ResultingSlotCount { get; init; }
		public decimal Price { get; init; }
		public int Quantity { get; init; }

		public BackpackExpansionItem ToDomain()
		{
			return new BackpackExpansionItem(
				Id,
				new BackpackExpansionItemDefinition(
					new InventoryItemTemplate(
						new CatalogCode(Code),
						new InventoryWeight(WeightGrams),
						MaximumStackSize),
					RequiredSlotCount,
					ResultingSlotCount,
					Price));
		}
	}

	private sealed class BackpackExpansionItemDefinitionPersistenceModel
	{
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int RequiredSlotCount { get; init; }
		public int ResultingSlotCount { get; init; }
		public decimal Price { get; init; }

		public BackpackExpansionItemDefinition ToDomain()
		{
			return new BackpackExpansionItemDefinition(
				new InventoryItemTemplate(
					new CatalogCode(Code),
					new InventoryWeight(WeightGrams),
					MaximumStackSize),
				RequiredSlotCount,
					ResultingSlotCount,
					Price);
		}
	}
}
