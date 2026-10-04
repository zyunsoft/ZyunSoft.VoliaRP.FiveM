using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence;

/// <summary>
/// PostgreSQL persistence обмежень країн.
/// </summary>
internal sealed class CountryRestrictionPersistence(
	NpgsqlDataSource dataSource,
	CountryRestrictionCache cache)
	: PostgreSqlPersistenceBase(dataSource), ICountryRestrictionRepository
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

		CountryRestrictionModel? model = await QuerySingleOrDefaultAsync<CountryRestrictionModel>(
			SelectSql,
			new { CountryId = countryId.Value },
			cancellationToken);

		CountryRestriction? restriction = model?.ToDomain();

		await cache.StoreAsync(countryId, restriction, cancellationToken);
		return restriction;
	}
}
