using FluentMigrator;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Records completed commands atomically with character creation to make retries durable.</summary>
[Migration(202610220100)]
public sealed class CreateCharacterCreationCommandsMigration : DatabaseMigration
{
	public override void Up()
	{
		ExecuteSql("""
		CREATE TABLE character_creation_commands (
			character_id uuid NOT NULL REFERENCES characters(item_id) ON DELETE CASCADE,
			operation_id uuid NOT NULL,
			fingerprint text NOT NULL,
			PRIMARY KEY (character_id, operation_id)
		);
		""");
	}

	public override void Down()
	{
		ExecuteSql("DROP TABLE character_creation_commands;");
	}
}
