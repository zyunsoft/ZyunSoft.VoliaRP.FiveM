using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Users;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює локальних користувачів FiveM, ідентифікованих набором зовнішніх ідентифікаторів.
/// </summary>
[Migration(202608010400)]
public sealed class CreateUsersMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		if (Schema.Table(UserTableNames.Users).Exists())
		{
			return;
		}

		_ = Create.Table(UserTableNames.Users)
			.WithColumn("inventory_id").AsGuid().PrimaryKey()
				.ForeignKey("fk_users_inventory", "inventories", "id").OnDelete(System.Data.Rule.Cascade)
			.WithColumn("fivem").AsString(256).NotNullable()
			.WithColumn("license").AsString(256).NotNullable()
			.WithColumn("discord").AsString(256).NotNullable()
			.WithColumn("settings").AsCustom("jsonb").NotNullable().WithDefaultValue("{}")
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_users_fivem")
			.OnTable(UserTableNames.Users)
			.OnColumn("fivem").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_license")
			.OnTable(UserTableNames.Users)
			.OnColumn("license").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_discord")
			.OnTable(UserTableNames.Users)
			.OnColumn("discord").Ascending()
			.WithOptions().Unique();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(UserTableNames.Users);
	}
}
