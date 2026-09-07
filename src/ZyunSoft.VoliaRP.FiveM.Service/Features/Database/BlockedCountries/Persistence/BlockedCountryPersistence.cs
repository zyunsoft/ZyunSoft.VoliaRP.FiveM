using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Values.CountryCode;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Persistence;

/// <summary>
/// PostgreSQL persistence списку заблокованих країн.
/// </summary>
internal sealed class BlockedCountryPersistence(
	NpgsqlDataSource dataSource,
	BlockedCountryCache cache) : BlockedCountryRepository
{
	private const string SelectSql = """
		SELECT EXISTS (
			SELECT 1
			FROM blocked_countries
			WHERE country_code = @CountryCode
		);
		""";

	public override async Task<bool> IsBlockedAsync(
		CountryCode countryCode,
		CancellationToken cancellationToken = default)
	{
		BlockedCountryCacheModel? cachedModel = await cache.FindAsync(countryCode, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.IsBlocked;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		var isBlocked = await connection.ExecuteScalarAsync<bool>(new CommandDefinition(
			SelectSql,
			new { CountryCode = countryCode.Value },
			cancellationToken: cancellationToken));

		await cache.StoreAsync(countryCode, isBlocked, cancellationToken);
		return isBlocked;
	}
}
