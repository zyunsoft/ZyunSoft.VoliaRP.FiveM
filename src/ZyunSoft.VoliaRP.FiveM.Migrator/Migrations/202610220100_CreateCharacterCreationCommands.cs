using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Фіксує завершені команди атомарно зі змінами персонажа.</summary>
[Migration(202610220100)]
public sealed class CreateCharacterCreationCommandsMigration : DatabaseMigration
{
	public override void Up()
	{
		_ = Create.Table(CharacterTableNames.CreationCommands)
			.WithColumn("character_id").AsGuid().NotNullable()
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("fingerprint").AsString(64).NotNullable();
		_ = Create.PrimaryKey("pk_character_creation_commands").OnTable(CharacterTableNames.CreationCommands).Columns("character_id", "operation_id");
		_ = Create.ForeignKey("fk_character_creation_commands_character")
			.FromTable(CharacterTableNames.CreationCommands).ForeignColumn("character_id")
			.ToTable(CharacterTableNames.Characters).PrimaryColumn("item_id").OnDelete(Rule.Cascade);
	}
	public override void Down()
	{
		DeleteTableIfExists(CharacterTableNames.CreationCommands);
	}
}
