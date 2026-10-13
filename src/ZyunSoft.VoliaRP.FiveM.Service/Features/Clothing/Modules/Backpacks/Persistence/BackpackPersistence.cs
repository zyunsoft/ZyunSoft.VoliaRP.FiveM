using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Persistence;

/// <summary>PostgreSQL-збереження рюкзаків та їхніх базових місткостей.</summary>
internal sealed class BackpackPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	IBackpackExpansionItemRepository expansionItemRepository,
	IClothingItemRepository clothingItemRepository,
	IClothingOutfitRepository outfitRepository)
	: InventoryPersistenceBase(dataSource, transaction), IBackpackRepository
{
	private const string FindSql = """
		SELECT backpack.item_id AS Id,
			backpack.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			backpack_template.initial_slot_count AS InitialSlotCount,
			items.quantity AS Quantity
		FROM backpack_items AS backpack
		INNER JOIN backpack_item_templates AS backpack_template ON backpack_template.code = backpack.code
		INNER JOIN inventory_item_templates AS template ON template.code = backpack.code
		INNER JOIN inventory_items AS items ON items.id = backpack.item_id
		WHERE backpack.item_id = @Id;
		""";

	private const string FindDefinitionSql = """
		SELECT template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			backpack_template.initial_slot_count AS InitialSlotCount
		FROM backpack_item_templates AS backpack_template
		INNER JOIN inventory_item_templates AS template ON template.code = backpack_template.code
		WHERE backpack_template.code = @Code;
		""";

	private const string SaveSql = """
		INSERT INTO backpack_items (item_id, code)
		VALUES (@Id, @Code)
		ON CONFLICT (item_id) DO UPDATE SET code = EXCLUDED.code
		WHERE backpack_items.code IS DISTINCT FROM EXCLUDED.code;
		""";

	public async Task<Backpack?> FindByIdAsync(Guid id, int quantity, CancellationToken cancellationToken = default)
	{
		BackpackPersistenceModel? model = await QuerySingleOrDefaultAsync<BackpackPersistenceModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}
		if (model.Quantity != quantity)
		{
			throw new InvalidOperationException($"Кількість рюкзака {id} не відповідає спільному запису інвентаря.");
		}

		Backpack backpack = model.ToDomain();
		await LoadInventoryTreeAsync(
			backpack,
			async (itemId, itemQuantity, token) =>
			{
				ClothingOutfit? outfit = await outfitRepository.FindByIdAsync(itemId, token);
				if (outfit is not null)
				{
					return outfit;
				}

				BackpackExpansionItem? expansion = await expansionItemRepository.FindByIdAsync(itemId, itemQuantity, token);
				if (expansion is not null)
				{
					return expansion;
				}

				return await clothingItemRepository.FindByIdAsync(itemId, itemQuantity, token)
					?? throw new InvalidOperationException($"Предмет рюкзака {itemId} не знайдений.");
			},
			cancellationToken);
		return backpack;
	}

	public async Task<BackpackDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		BackpackDefinitionPersistenceModel? model = await QuerySingleOrDefaultAsync<BackpackDefinitionPersistenceModel>(
			FindDefinitionSql,
			new { Code = code.Value },
			cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(Backpack backpack, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(backpack);
		return ExecuteAsync(SaveSql, new { backpack.Id, Code = backpack.Code.Value }, cancellationToken);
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

	private sealed class BackpackPersistenceModel
	{
		public Guid Id { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int InitialSlotCount { get; init; }
		public int Quantity { get; init; }

		public Backpack ToDomain()
		{
			return new Backpack(
				Id,
				new BackpackDefinition(
					new InventoryItemTemplate(
						new CatalogCode(Code),
						new InventoryWeight(WeightGrams),
						MaximumStackSize),
					InitialSlotCount));
		}
	}

	private sealed class BackpackDefinitionPersistenceModel
	{
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int InitialSlotCount { get; init; }

		public BackpackDefinition ToDomain()
		{
			return new BackpackDefinition(
				new InventoryItemTemplate(
					new CatalogCode(Code),
					new InventoryWeight(WeightGrams),
					MaximumStackSize),
				InitialSlotCount);
		}
	}
}
