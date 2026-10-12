using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence;

/// <summary>
/// PostgreSQL-збереження властивостей предметів-комплектів одягу.
/// </summary>
internal sealed class OutfitPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction)
	: PostgreSqlPersistenceBase(dataSource, transaction), IOutfitRepository
{
	private const string FindSql = """
		SELECT item_id AS ItemId, name AS Name
		FROM clothing_outfits
		WHERE item_id = @ItemId;
		""";

	private const string SaveSql = """
		INSERT INTO clothing_outfits (item_id, name)
		VALUES (@ItemId, @Name)
		ON CONFLICT (item_id)
		DO UPDATE SET name = EXCLUDED.name;
		""";

	public async Task<Outfit?> FindAsync(
		InventoryItemId itemId,
		CancellationToken cancellationToken = default)
	{
		OutfitModel? model = await QuerySingleOrDefaultAsync<OutfitModel>(
			FindSql,
			new { itemId.Value },
			cancellationToken);
		return model?.ToDomain();
	}

	public Task SaveAsync(
		Outfit outfit,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		OutfitModel model = OutfitModel.FromDomain(outfit);
		return ExecuteCommandAsync(SaveSql, model, cancellationToken);
	}
}
