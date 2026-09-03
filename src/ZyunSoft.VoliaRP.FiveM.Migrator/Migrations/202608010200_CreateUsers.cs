using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює локальних користувачів FiveM, ідентифікованих набором зовнішніх ідентифікаторів.
/// </summary>
[Migration(202608010200)]
public sealed class CreateUsers : Migration
{
	/// <inheritdoc />
	public override void Up()
	{
		if (Schema.Table(DatabaseTableNames.Users).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.Users)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("fivem").AsString(256).NotNullable()
			.WithColumn("license").AsString(256).NotNullable()
			.WithColumn("discord").AsString(256).NotNullable()
			.WithColumn("state").AsCustom("jsonb").NotNullable()
				.WithDefaultValue("{}")
			.WithColumn("state_revision")
				.AsCustom("bigint CHECK (state_revision > 0)")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_users_fivem_license_discord")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("fivem").Ascending()
			.OnColumn("license").Ascending()
			.OnColumn("discord").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_fivem")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("fivem").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_license")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("license").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_discord")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("discord").Ascending()
			.WithOptions().Unique();
	}

	/// <inheritdoc />
	public override void Down()
	{
		if (Schema.Table(DatabaseTableNames.Users).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.Users);
		}
	}
}
