using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence;

/// <summary>
/// PostgreSQL persistence обмежень країн.
/// </summary>
internal sealed class CountryRestrictionPersistence(
	NpgsqlDataSource dataSource,
	CountryRestrictionCache cache) : ICountryRestrictionRepository
{
	private const string SelectSql = """
		SELECT country_id AS CountryId, reason AS Reason
		FROM country_restrictions
		WHERE country_id = @CountryId;
		""";

	public async Task<CountryRestriction?> GetAsync(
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

		CountryRestriction? restriction = model?.ToDomain();

		await cache.StoreAsync(countryId, restriction, cancellationToken);
		return restriction;
	}
}
