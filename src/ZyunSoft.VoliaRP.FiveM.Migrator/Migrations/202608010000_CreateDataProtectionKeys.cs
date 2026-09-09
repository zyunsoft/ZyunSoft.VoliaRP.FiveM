using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.DataProtection;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює таблицю ключів ASP.NET Core Data Protection.
/// </summary>
[Migration(202608010000)]
public sealed class CreateDataProtectionKeysMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		if (Schema.Table(DataProtectionTableNames.DataProtectionKeys).Exists())
		{
			return;
		}

		_ = Create.Table(DataProtectionTableNames.DataProtectionKeys)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("friendly_name").AsString(512).Nullable()
			.WithColumn("xml").AsCustom("text").NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ix_data_protection_keys_created_at")
			.OnTable(DataProtectionTableNames.DataProtectionKeys)
			.OnColumn("created_at")
			.Ascending();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(DataProtectionTableNames.DataProtectionKeys);
	}
}
