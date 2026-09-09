using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence;

/// <summary>
/// Читає незмінну конфігурацію шаблону інвентаря.
/// </summary>
internal sealed class InventoryTemplateStore
{
	private const string SelectSql = """
		SELECT
			owner_type AS OwnerType,
			type AS Type,
			slot_count AS SlotCount,
			max_weight_grams AS MaxWeightGrams,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_templates
		WHERE owner_type = @OwnerType
			AND type = @Type;
	""";

	private const string SelectForUpdateSql = """
		SELECT
			owner_type AS OwnerType,
			type AS Type,
			slot_count AS SlotCount,
			max_weight_grams AS MaxWeightGrams,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_templates
		WHERE owner_type = @OwnerType
			AND type = @Type
		FOR UPDATE;
	""";

	internal static async Task<InventoryTemplateModel> GetAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		bool forUpdate = false,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		InventoryTemplateModel? model = await connection.QuerySingleOrDefaultAsync<InventoryTemplateModel>(new CommandDefinition(
			forUpdate ? SelectForUpdateSql : SelectSql,
			new
			{
				OwnerType = (short)id.OwnerType,
				Type = (short)id.Type
			},
			transaction,
			cancellationToken: cancellationToken));

		return model ?? throw new InventoryTemplateRequiredException();
	}
}
