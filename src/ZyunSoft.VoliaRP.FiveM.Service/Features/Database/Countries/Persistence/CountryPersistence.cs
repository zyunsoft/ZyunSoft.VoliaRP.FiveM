using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Models;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence;

/// <summary>
/// PostgreSQL persistence довідника країн.
/// </summary>
internal sealed class CountryPersistence(
	NpgsqlDataSource dataSource,
	CountryCache cache) : CountryRepository
{
	private const string SelectSql = """
		SELECT id AS CountryId, code AS CountryCode
		FROM countries
		WHERE code = @CountryCode;
		""";

	public override async Task<Country?> GetAsync(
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

		Country? country = model is null
			? null
			: new Country(new CountryId(model.CountryId!.Value), new CountryCode(model.CountryCode));

		await cache.StoreAsync(countryCode, country, cancellationToken);
		return country;
	}
}
