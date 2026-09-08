using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Models;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence;

/// <summary>
/// PostgreSQL persistence обмежень країн.
/// </summary>
internal sealed class CountryRestrictionPersistence(
	NpgsqlDataSource dataSource,
	CountryRestrictionCache cache) : CountryRestrictionRepository
{
	private const string SelectSql = """
		SELECT country_id AS CountryId, reason AS Reason
		FROM country_restrictions
		WHERE country_id = @CountryId;
		""";

	public override async Task<CountryRestriction?> GetAsync(
		CountryId countryId,
		CancellationToken cancellationToken = default)
	{
		CountryRestrictionCacheModel? cachedModel = await cache.FindAsync(countryId, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.IsRestricted
				? new CountryRestriction(countryId, cachedModel.Reason!)
				: null;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		CountryRestrictionModel? model = await connection.QuerySingleOrDefaultAsync<CountryRestrictionModel>(new CommandDefinition(
			SelectSql,
			new { CountryId = countryId.Value },
			cancellationToken: cancellationToken));

		CountryRestriction? restriction = model is null
			? null
			: new CountryRestriction(new CountryId(model.CountryId), model.Reason!);

		await cache.StoreAsync(countryId, restriction, cancellationToken);
		return restriction;
	}
}
