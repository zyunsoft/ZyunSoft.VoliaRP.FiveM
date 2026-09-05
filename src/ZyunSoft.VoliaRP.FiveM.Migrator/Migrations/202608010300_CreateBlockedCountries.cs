using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює список країн, доступ з яких обмежений.
/// </summary>
[Migration(202608010300)]
public sealed class CreateBlockedCountries : Migration
{
	/// <inheritdoc />
	public override void Up()
	{
		if (Schema.Table(DatabaseTableNames.BlockedCountries).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.BlockedCountries)
			.WithColumn("country_code").AsString(2).PrimaryKey()
			.WithColumn("reason").AsString(256).Nullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Insert.IntoTable(DatabaseTableNames.BlockedCountries).Row(new
		{
			country_code = "RU",
			reason = "Держава-агресор"
		});

		_ = Insert.IntoTable(DatabaseTableNames.BlockedCountries).Row(new
		{
			country_code = "BY",
			reason = "Підтримка агресії росії"
		});

		_ = Insert.IntoTable(DatabaseTableNames.BlockedCountries).Row(new
		{
			country_code = "IR",
			reason = "Військова підтримка росії"
		});

		_ = Insert.IntoTable(DatabaseTableNames.BlockedCountries).Row(new
		{
			country_code = "KP",
			reason = "Військова підтримка росії"
		});
	}

	/// <inheritdoc />
	public override void Down()
	{
		if (Schema.Table(DatabaseTableNames.BlockedCountries).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.BlockedCountries);
		}
	}
}
