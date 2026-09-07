using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence;

/// <summary>
/// Читає незмінну конфігурацію шаблону інвентаря.
/// </summary>
internal static class InventoryTemplatePersistence
{
	private const string SelectSql = """
		SELECT
			owner_type AS OwnerType,
			type AS Type,
			slot_count AS SlotCount,
			max_weight_grams AS MaxWeightGrams,
			allow_nested AS AllowNested,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_templates
		WHERE owner_type = @OwnerType
			AND type = @Type;
		""";

	internal static Task<InventoryTemplateModel?> FindAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return connection.QuerySingleOrDefaultAsync<InventoryTemplateModel>(new CommandDefinition(
			SelectSql,
			new
			{
				OwnerType = (short)id.OwnerType,
				Type = (short)id.Type
			},
			transaction,
			cancellationToken: cancellationToken));
	}
}
