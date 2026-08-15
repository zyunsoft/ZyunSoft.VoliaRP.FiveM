using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Constants;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Створює незавершені редактори персонажів.</summary>
[Migration(202608010400)]
public sealed class CreateCharacterDrafts : Migration
{
	public override void Up()
	{
		if (Schema.Table(DatabaseTableNames.CharacterDrafts).Exists())
		{
			return;
		}

		_ = Create.Table(DatabaseTableNames.CharacterDrafts)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("user_id").AsInt64().NotNullable()
			.WithColumn("character_id").AsInt64().Nullable()
			.WithColumn("data").AsCustom("jsonb").NotNullable()
			.WithColumn("version").AsInt32().NotNullable().WithDefaultValue(1)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("expires_at").AsDateTimeOffset().NotNullable();

		Create.ForeignKey("fk_character_drafts_users")
			.FromTable(DatabaseTableNames.CharacterDrafts).ForeignColumn("user_id")
			.ToTable(DatabaseTableNames.Users).PrimaryColumn("id")
			.OnDeleteOrUpdate(Rule.Cascade);

		Create.ForeignKey("fk_character_drafts_characters")
			.FromTable(DatabaseTableNames.CharacterDrafts).ForeignColumn("character_id")
			.ToTable(DatabaseTableNames.Characters).PrimaryColumn("id")
			.OnDeleteOrUpdate(Rule.Cascade);

		_ = Create.Index("ux_character_drafts_user_id")
			.OnTable(DatabaseTableNames.CharacterDrafts)
			.OnColumn("user_id").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ix_character_drafts_expires_at")
			.OnTable(DatabaseTableNames.CharacterDrafts)
			.OnColumn("expires_at").Ascending();
	}

	public override void Down()
	{
		if (Schema.Table(DatabaseTableNames.CharacterDrafts).Exists())
		{
			_ = Delete.Table(DatabaseTableNames.CharacterDrafts);
		}
	}
}
