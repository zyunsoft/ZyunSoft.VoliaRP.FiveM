using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Переставляє службові слоти перед кишенями та переносить наявні предмети.</summary>
[Migration(202610200200)]
public sealed class ReorderCharacterInventorySlotsMigration : DatabaseMigration
{
	public override void Up()
	{
		ExecuteSql($"ALTER TABLE {CharacterTableNames.Characters} DROP CONSTRAINT ck_characters_equipped_item_return_slot;");

		ExecuteSql($"""
			UPDATE {InventoryTableNames.Contents} AS contents
			SET slot = contents.slot + 100
			FROM {InventoryTableNames.Inventories} AS inventories
			INNER JOIN {CharacterTableNames.Characters} AS characters
				ON characters.item_id = inventories.id
			WHERE contents.inventory_id = inventories.id
				AND contents.slot BETWEEN 3 AND 19;

			UPDATE {InventoryTableNames.Contents} AS contents
			SET slot = CASE contents.slot
				WHEN 103 THEN 10
				WHEN 104 THEN 11
				WHEN 105 THEN 12
				WHEN 106 THEN 13
				WHEN 107 THEN 14
				WHEN 108 THEN 15
				WHEN 109 THEN 16
				WHEN 110 THEN 17
				WHEN 111 THEN 18
				WHEN 112 THEN 19
				WHEN 113 THEN 5
				WHEN 114 THEN 6
				WHEN 115 THEN 7
				WHEN 116 THEN 8
				WHEN 117 THEN 9
				WHEN 118 THEN 4
				WHEN 119 THEN 3
			END
			FROM {InventoryTableNames.Inventories} AS inventories
			INNER JOIN {CharacterTableNames.Characters} AS characters
				ON characters.item_id = inventories.id
			WHERE contents.inventory_id = inventories.id
				AND contents.slot BETWEEN 103 AND 119;

			UPDATE {CharacterTableNames.Characters}
			SET equipped_item_return_slot = CASE
				WHEN equipped_item_return_slot BETWEEN 3 AND 12 THEN equipped_item_return_slot + 7
				WHEN equipped_item_return_slot BETWEEN 13 AND 17 THEN equipped_item_return_slot - 8
			END
			WHERE equipped_item_return_slot IS NOT NULL;

		ALTER TABLE {CharacterTableNames.Characters}
			ADD CONSTRAINT ck_characters_equipped_item_return_slot CHECK (
				equipped_item_return_slot IS NULL OR equipped_item_return_slot BETWEEN 5 AND 19
			);
		""");
	}

	public override void Down()
	{
		ExecuteSql($"ALTER TABLE {CharacterTableNames.Characters} DROP CONSTRAINT ck_characters_equipped_item_return_slot;");

		ExecuteSql($"""
			UPDATE {InventoryTableNames.Contents} AS contents
			SET slot = contents.slot + 100
			FROM {InventoryTableNames.Inventories} AS inventories
			INNER JOIN {CharacterTableNames.Characters} AS characters
				ON characters.item_id = inventories.id
			WHERE contents.inventory_id = inventories.id
				AND contents.slot BETWEEN 3 AND 19;

			UPDATE {InventoryTableNames.Contents} AS contents
			SET slot = CASE contents.slot
				WHEN 103 THEN 119
				WHEN 104 THEN 118
				WHEN 105 THEN 113
				WHEN 106 THEN 114
				WHEN 107 THEN 115
				WHEN 108 THEN 116
				WHEN 109 THEN 117
				WHEN 110 THEN 3
				WHEN 111 THEN 4
				WHEN 112 THEN 5
				WHEN 113 THEN 6
				WHEN 114 THEN 7
				WHEN 115 THEN 8
				WHEN 116 THEN 9
				WHEN 117 THEN 10
				WHEN 118 THEN 11
				WHEN 119 THEN 12
			END
			FROM {InventoryTableNames.Inventories} AS inventories
			INNER JOIN {CharacterTableNames.Characters} AS characters
				ON characters.item_id = inventories.id
			WHERE contents.inventory_id = inventories.id
				AND contents.slot BETWEEN 103 AND 119;

			UPDATE {CharacterTableNames.Characters}
			SET equipped_item_return_slot = CASE
				WHEN equipped_item_return_slot BETWEEN 5 AND 9 THEN equipped_item_return_slot + 8
				WHEN equipped_item_return_slot BETWEEN 10 AND 19 THEN equipped_item_return_slot - 7
			END
			WHERE equipped_item_return_slot IS NOT NULL;

		ALTER TABLE {CharacterTableNames.Characters}
			ADD CONSTRAINT ck_characters_equipped_item_return_slot CHECK (
				equipped_item_return_slot IS NULL OR equipped_item_return_slot BETWEEN 3 AND 17
			);
		""");
	}
}
