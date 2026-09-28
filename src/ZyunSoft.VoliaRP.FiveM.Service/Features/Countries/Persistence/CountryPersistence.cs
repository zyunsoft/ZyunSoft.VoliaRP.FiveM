using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence;

/// <summary>
/// PostgreSQL persistence довідника країн.
/// </summary>
internal sealed class CountryPersistence(
	NpgsqlDataSource dataSource,
	CountryCache cache) : ICountryRepository
{
	private const string SelectSql = """
		SELECT id AS CountryId, code AS CountryCode
		FROM countries
		WHERE code = @CountryCode;
		""";

	public async Task<Country?> GetAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default)
	{
		CountryCacheModel? cachedModel = await cache.FindAsync(countryCode, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.IsFound
				? new Country(new CountryId(cachedModel.CountryId!.Value), countryCode)
				: null;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		CountryModel? model = await connection.QuerySingleOrDefaultAsync<CountryModel>(new CommandDefinition(
			SelectSql,
			new { CountryCode = countryCode.Value },
			cancellationToken: cancellationToken));

		Country? country = model?.ToDomain();

		await cache.StoreAsync(countryCode, country, cancellationToken);
		return country;
	}
}
