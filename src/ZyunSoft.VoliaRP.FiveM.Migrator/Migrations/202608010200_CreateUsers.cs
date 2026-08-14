using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Створює локальних користувачів FiveM, пов'язаних з Identity.</summary>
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
			.WithColumn("identity_user_id").AsGuid().NotNullable()
			.WithColumn("social_club_id").AsString(256).Nullable()
			.WithColumn("discord_id").AsString(256).NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.Index("ux_users_identity_user_id")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("identity_user_id")
			.Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_social_club_id")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("social_club_id")
			.Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ux_users_discord_id")
			.OnTable(DatabaseTableNames.Users)
			.OnColumn("discord_id")
			.Ascending()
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
