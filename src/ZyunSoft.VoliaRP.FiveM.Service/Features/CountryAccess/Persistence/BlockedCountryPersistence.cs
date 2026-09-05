using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence;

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
		string countryCode,
		CancellationToken cancellationToken = default)
	{
		var normalizedCode = CountryCode.Normalize(countryCode);
		if (normalizedCode is null)
		{
			return false;
		}

		BlockedCountryCacheModel? cachedModel = await cache.FindAsync(normalizedCode, cancellationToken);
		if (cachedModel is not null)
		{
			return cachedModel.IsBlocked;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		var isBlocked = await connection.ExecuteScalarAsync<bool>(new CommandDefinition(
			SelectSql,
			new { CountryCode = normalizedCode },
			cancellationToken: cancellationToken));

		await cache.StoreAsync(normalizedCode, isBlocked, cancellationToken);
		return isBlocked;
	}
}
