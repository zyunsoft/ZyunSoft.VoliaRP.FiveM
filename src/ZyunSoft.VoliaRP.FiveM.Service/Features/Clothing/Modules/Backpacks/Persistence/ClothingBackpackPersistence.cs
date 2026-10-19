using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Persistence;

/// <summary>PostgreSQL-збереження рюкзаків і їхнього поточного типу.</summary>
internal sealed class ClothingBackpackPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	IClothingOutfitRepository outfitRepository,
	IClothingRepository clothingRepository)
	: InventoryPersistenceBase(dataSource, transaction), IClothingBackpackRepository
{
	private const string FindSql = """
		SELECT backpack.item_id AS Id,
			backpack.code AS Code,
			backpack.type AS Type,
			backpack_template.default_type AS DefaultType,
			clothing.gender AS Gender,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			items.quantity AS Quantity
		FROM backpack_items AS backpack
		INNER JOIN backpack_item_templates AS backpack_template ON backpack_template.code = backpack.code
		INNER JOIN clothing_item_templates AS clothing ON clothing.code = backpack.code
		INNER JOIN inventory_item_templates AS template ON template.code = backpack.code
		INNER JOIN inventory_items AS items ON items.id = backpack.item_id
		WHERE backpack.item_id = @Id
			AND clothing.clothing_type = @BackpackType;
		""";

	private const string FindDefinitionSql = """
		SELECT
			backpack_template.default_type AS DefaultType,
			clothing.gender AS Gender,
			template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize
		FROM backpack_item_templates AS backpack_template
		INNER JOIN clothing_item_templates AS clothing ON clothing.code = backpack_template.code
		INNER JOIN inventory_item_templates AS template ON template.code = backpack_template.code
		WHERE backpack_template.code = @Code
			AND clothing.clothing_type = @BackpackType;
		""";

	private const string SaveSql = """
		INSERT INTO backpack_items (item_id, code, type)
		VALUES (@Id, @Code, @Type)
		ON CONFLICT (item_id) DO UPDATE
		SET type = EXCLUDED.type
		WHERE backpack_items.code = EXCLUDED.code
			AND backpack_items.type < EXCLUDED.type;
		""";

	public async Task<ClothingBackpack?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default)
	{
		ClothingBackpackModel? model = await QuerySingleOrDefaultAsync<ClothingBackpackModel>(
			FindSql,
			new { Id = id, BackpackType = (short)ClothingType.Backpack },
			cancellationToken);
		if (model is null)
		{
			return null;
		}
		if (model.Quantity != quantity)
		{
			throw new InvalidOperationException($"Кількість рюкзака {id} не відповідає спільному запису інвентаря.");
		}

		ClothingBackpack backpack = model.ToDomain();
		await LoadInventoryTreeAsync(
			backpack,
			async (itemId, itemQuantity, token) =>
			{
				ClothingOutfit? outfit = await outfitRepository.FindByIdAsync(itemId, token);
				if (outfit is not null)
				{
					return outfit;
				}

				return await clothingRepository.FindByIdAsync(itemId, itemQuantity, token)
					?? throw new InvalidOperationException($"Предмет рюкзака {itemId} не знайдений.");
			},
			cancellationToken);
		return backpack;
	}

	public async Task<ClothingBackpackDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		ClothingBackpackDefinitionPersistenceModel? model =
			await QuerySingleOrDefaultAsync<ClothingBackpackDefinitionPersistenceModel>(
				FindDefinitionSql,
				new { Code = code.Value, BackpackType = (short)ClothingType.Backpack },
				cancellationToken);
		return model?.ToDomain();
	}

	public async Task SaveAsync(ClothingBackpack backpack, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(backpack);
		var affectedRows = await ExecuteAsync(
			SaveSql,
			new
			{
				backpack.Id,
				Code = backpack.Code.Value,
				Type = (short)backpack.Type
			},
			cancellationToken);
		if (affectedRows == 0)
		{
			throw new ClothingBackpackTypeUpgradeConflictException();
		}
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

	private sealed class ClothingBackpackDefinitionPersistenceModel
	{
		public short DefaultType { get; init; }
		public short Gender { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }

		public ClothingBackpackDefinition ToDomain()
		{
			InventoryItemTemplate inventoryTemplate = new(
				new CatalogCode(Code),
				new InventoryWeight(WeightGrams),
				MaximumStackSize);
			return new ClothingBackpackDefinition(
				inventoryTemplate,
				(ClothingBackpackType)DefaultType,
				ClothingGender.From(Gender));
		}
	}
}
