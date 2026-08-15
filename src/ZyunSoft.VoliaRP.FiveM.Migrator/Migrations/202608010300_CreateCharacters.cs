using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Створює збережених персонажів локального користувача.</summary>
[Migration(202608010300)]
public sealed class CreateCharacters : Migration
{
	public override void Up()
	{
		if (Schema.Table(DatabaseTableNames.Characters).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.Characters)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("user_id").AsInt64().NotNullable()
			.WithColumn("first_name").AsString(64).NotNullable()
			.WithColumn("birth_surname").AsString(64).NotNullable()
			.WithColumn("current_surname").AsString(64).NotNullable()
			.WithColumn("surname_origin").AsInt16().NotNullable().WithDefaultValue(1)
			.WithColumn("status").AsInt16().NotNullable().WithDefaultValue(1)
			.WithColumn("model_id").AsString(128).NotNullable()
			.WithColumn("model_gender").AsInt16().NotNullable()
			.WithColumn("appearance").AsCustom("jsonb").NotNullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		Create.ForeignKey("fk_characters_users")
			.FromTable(DatabaseTableNames.Characters).ForeignColumn("user_id")
			.ToTable(DatabaseTableNames.Users).PrimaryColumn("id")
			.OnDeleteOrUpdate(Rule.Cascade);

		Execute.Sql($"""
			ALTER TABLE {DatabaseTableNames.Characters}
				ADD CONSTRAINT ck_characters_surname_origin CHECK (surname_origin = 1),
				ADD CONSTRAINT ck_characters_status CHECK (status IN (1, 2)),
				ADD CONSTRAINT ck_characters_model_gender CHECK (model_gender IN (1, 2));
			""");

		_ = Create.Index("ux_characters_user_id")
			.OnTable(DatabaseTableNames.Characters)
			.OnColumn("user_id").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ix_characters_user_status")
			.OnTable(DatabaseTableNames.Characters)
			.OnColumn("user_id").Ascending()
			.OnColumn("status").Ascending();
	}

	public override void Down()
	{
		if (Schema.Table(DatabaseTableNames.Characters).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.Characters);
		}
	}
}
