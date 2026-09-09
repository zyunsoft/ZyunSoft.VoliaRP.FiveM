using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Countries;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює довідник країн і модуль обмежень країн.
/// </summary>
[Migration(202608010300)]
public sealed class CreateCountriesMigration : CountryMigration
{
	private const string CountryCodes = """
		AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ BA BB BD BE BF BG BH BI BJ BL BM BN BO BQ BR BS BT BV BW BY BZ
		CA CC CD CF CG CH CI CK CL CM CN CO CR CU CV CW CX CY CZ DE DJ DK DM DO DZ EC EE EG EH ER ES ET FI FJ FK FM FO FR
		GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS GT GU GW GY HK HM HN HR HT HU ID IE IL IM IN IO IQ IR IS IT JE JM JO
		JP KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LI LK LR LS LT LU LV LY MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS
		MT MU MV MW MX MY MZ NA NC NE NF NG NI NL NO NP NR NU NZ OM PA PE PF PG PH PK PL PM PN PR PS PT PW PY QA RE RO RS RU
		RW SA SB SC SD SE SG SH SI SJ SK SL SM SN SO SR SS ST SV SX SY SZ TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ
		UA UG UM US UY UZ VA VC VE VG VI VN VU WF WS YE YT ZA ZM ZW
		""";

	/// <inheritdoc />
	public override void Up()
	{
		CreateCountries();
		CreateCountryRestrictions();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(CountryTableNames.CountryRestrictions);
		DeleteTableIfExists(CountryTableNames.Countries);
	}

	private void CreateCountries()
	{
		if (Schema.Table(CountryTableNames.Countries).Exists())
		{
			return;
		}

		_ = Create.Table(CountryTableNames.Countries)
			.WithColumn("id").AsInt64().NotNullable().PrimaryKey().Identity()
			.WithColumn("code").AsString(2).NotNullable();

		_ = Create.Index("ux_countries_code")
			.OnTable(CountryTableNames.Countries)
			.OnColumn("code").Ascending()
			.WithOptions().Unique();

		foreach (var countryCode in CountryCodes.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries))
		{
			_ = Insert.IntoTable(CountryTableNames.Countries).Row(new
			{
				code = countryCode
			});
		}
	}

	private void CreateCountryRestrictions()
	{
		if (Schema.Table(CountryTableNames.CountryRestrictions).Exists())
		{
			return;
		}

		_ = Create.Table(CountryTableNames.CountryRestrictions)
			.WithColumn("country_id").AsInt64().NotNullable().PrimaryKey()
			.WithColumn("reason").AsString(512).NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		CreateForeignKeyIfMissing(
			"fk_country_restrictions_country",
			CountryTableNames.CountryRestrictions,
			["country_id"],
			CountryTableNames.Countries,
			["id"]);

		SeedCountryRestrictions(
			("RU", "Агресія проти України та окупація українських територій"),
			("BY", "Підтримка та сприяння російській агресії проти України"),
			("IR", "Військова підтримка росії у війні проти України, підтримка терористичних угруповань та систематичні порушення прав людини"),
			("KP", "Військова підтримка росії у війні проти України, розвиток ядерної та ракетної програм і систематичні порушення прав людини"));
	}
}
