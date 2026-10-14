using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Persistence;

/// <summary>PostgreSQL-збереження лінз та їхніх визначень.</summary>
internal sealed class LensPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: InventoryPersistenceBase(dataSource, transaction), ILensRepository
{
	private const string FindSql = """
		SELECT lens.item_id AS Id,
			lens.code AS Code,
			lens.expires_at AS ExpiresAt,
			definition.eye_color_code AS EyeColorCode,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize,
			items.quantity AS Quantity
		FROM lenses AS lens
		INNER JOIN lens_item_templates AS definition ON definition.code = lens.code
		INNER JOIN inventory_item_templates AS template ON template.code = lens.code
		INNER JOIN inventory_items AS items ON items.id = lens.item_id
		WHERE lens.item_id = @Id;
		""";

	private const string FindDefinitionSql = """
		SELECT definition.eye_color_code AS EyeColorCode,
			template.code AS Code,
			template.weight_grams AS WeightGrams,
			template.maximum_stack_size AS MaximumStackSize
		FROM lens_item_templates AS definition
		INNER JOIN inventory_item_templates AS template ON template.code = definition.code
		WHERE definition.code = @Code;
		""";

	private const string SaveSql = """
		INSERT INTO lenses (item_id, code, expires_at)
		VALUES (@Id, @Code, @ExpiresAt)
		ON CONFLICT (item_id) DO UPDATE
		SET code = EXCLUDED.code,
			expires_at = EXCLUDED.expires_at
		WHERE lenses.code IS DISTINCT FROM EXCLUDED.code
			OR lenses.expires_at IS DISTINCT FROM EXCLUDED.expires_at;
		""";

	public async Task<Lens?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default)
	{
		LensPersistenceModel? model = await QuerySingleOrDefaultAsync<LensPersistenceModel>(
			FindSql,
			new { Id = id },
			cancellationToken);
		if (model is null)
		{
			return null;
		}
		if (model.Quantity != quantity)
		{
			throw new InvalidOperationException($"Кількість лінзи {id} не відповідає спільному запису інвентаря.");
		}

		return model.ToDomain();
	}

	public async Task<LensDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(code);
		LensDefinitionPersistenceModel? model =
			await QuerySingleOrDefaultAsync<LensDefinitionPersistenceModel>(
				FindDefinitionSql,
				new { Code = code.Value },
				cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(Lens lens, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(lens);
		return ExecuteAsync(
			SaveSql,
			new { lens.Id, Code = lens.Code.Value, lens.ExpiresAt },
			cancellationToken);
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

	private sealed class LensDefinitionPersistenceModel
	{
		public short EyeColorCode { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }

		public LensDefinition ToDomain()
		{
			return new LensDefinition(
				new InventoryItemTemplate(
					new CatalogCode(Code),
					new InventoryWeight(WeightGrams),
					MaximumStackSize),
				new EyeColorCode(EyeColorCode));
		}
	}

	private sealed class LensPersistenceModel
	{
		public Guid Id { get; init; }
		public short EyeColorCode { get; init; }
		public string Code { get; init; } = string.Empty;
		public long WeightGrams { get; init; }
		public int MaximumStackSize { get; init; }
		public int Quantity { get; init; }
		public DateTimeOffset ExpiresAt { get; init; }

		public Lens ToDomain()
		{
			LensDefinition definition = new(
				new InventoryItemTemplate(
					new CatalogCode(Code),
					new InventoryWeight(WeightGrams),
					MaximumStackSize),
				new EyeColorCode(EyeColorCode));
			return new Lens(Id, definition, ExpiresAt, Quantity);
		}
	}
}
