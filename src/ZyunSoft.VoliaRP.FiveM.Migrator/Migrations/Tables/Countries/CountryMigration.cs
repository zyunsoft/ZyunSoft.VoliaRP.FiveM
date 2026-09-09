namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Countries;

/// <summary>
/// Базова міграція зі спільними seed-операціями країн.
/// </summary>
public abstract class CountryMigration : DatabaseMigration
{
	protected void SeedCountryRestrictions(params (string CountryCode, string Reason)[] restrictions)
	{
		ArgumentNullException.ThrowIfNull(restrictions);

		foreach ((var countryCode, var reason) in restrictions)
		{
			ExecuteSql($"""
				INSERT INTO "{CountryTableNames.CountryRestrictions}" (country_id, reason)
				SELECT id, {ToSqlLiteral(reason)}
				FROM "{CountryTableNames.Countries}"
				WHERE code = {ToSqlLiteral(countryCode)}
				ON CONFLICT (country_id) DO UPDATE SET
					reason = EXCLUDED.reason,
					updated_at = CURRENT_TIMESTAMP;
				""");
		}
	}
}
