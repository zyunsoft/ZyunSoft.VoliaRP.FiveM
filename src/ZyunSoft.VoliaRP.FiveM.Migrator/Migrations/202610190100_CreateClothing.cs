using System.Text.Json;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Clothing;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Створює таблиці каталогу одягу, предметів одягу, рюкзаків та аутфітів.</summary>
[Migration(202610190100)]
public sealed class CreateClothingMigration : ClothingMigration
{
	public override void Up()
	{
		ExecuteSql($"""
			CREATE TABLE IF NOT EXISTS {ClothingTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				clothing_type smallint NOT NULL,
				gender smallint NOT NULL,
				CONSTRAINT ck_clothing_item_templates_type_supported CHECK (clothing_type BETWEEN 1 AND 15),
				CONSTRAINT ck_clothing_item_templates_gender_supported CHECK (gender BETWEEN 0 AND 2),
				CONSTRAINT ck_clothing_item_templates_code_non_empty CHECK (length(trim(code)) > 0),
				CONSTRAINT fk_clothing_item_templates_inventory_template FOREIGN KEY (code)
					REFERENCES {InventoryTableNames.ItemTemplates} (code)
			);

			ALTER TABLE {ClothingTableNames.ItemTemplates}
				ADD COLUMN IF NOT EXISTS gender smallint NOT NULL DEFAULT 0;
			UPDATE {ClothingTableNames.ItemTemplates}
				SET gender = CASE
					WHEN code LIKE 'starter.male.%' THEN 1
					WHEN code LIKE 'starter.female.%' THEN 2
					ELSE gender
				END;
			ALTER TABLE {ClothingTableNames.ItemTemplates} ALTER COLUMN gender DROP DEFAULT;

			DO $$
			BEGIN
				IF NOT EXISTS (
					SELECT 1 FROM pg_constraint
					WHERE conname = 'ck_clothing_item_templates_gender_supported'
						AND conrelid = '{ClothingTableNames.ItemTemplates}'::regclass
				) THEN
					ALTER TABLE {ClothingTableNames.ItemTemplates}
						ADD CONSTRAINT ck_clothing_item_templates_gender_supported CHECK (gender BETWEEN 0 AND 2);
				END IF;
			END $$;

			CREATE TABLE IF NOT EXISTS {ClothingTableNames.Items} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				CONSTRAINT fk_clothing_items_template FOREIGN KEY (code)
					REFERENCES {ClothingTableNames.ItemTemplates} (code),
				CONSTRAINT fk_clothing_items_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE IF NOT EXISTS {BackpackTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				default_type smallint NOT NULL,
				CONSTRAINT ck_backpack_item_templates_default_type CHECK (default_type BETWEEN 1 AND 3),
				CONSTRAINT fk_backpack_item_templates_clothing_template FOREIGN KEY (code)
					REFERENCES {ClothingTableNames.ItemTemplates} (code)
			);

			CREATE TABLE IF NOT EXISTS {BackpackTableNames.Items} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				type smallint NOT NULL,
				CONSTRAINT ck_backpack_items_type CHECK (type BETWEEN 1 AND 3),
				CONSTRAINT fk_backpack_items_template FOREIGN KEY (code)
					REFERENCES {BackpackTableNames.ItemTemplates} (code),
				CONSTRAINT fk_backpack_items_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

			CREATE TABLE IF NOT EXISTS {ClothingTableNames.Outfits} (
				item_id uuid PRIMARY KEY,
				name varchar(64) NOT NULL,
				CONSTRAINT ck_clothing_outfits_name_non_empty CHECK (length(trim(name)) > 0),
				CONSTRAINT fk_clothing_outfits_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);
			""");

		SeedCatalog("Volia.StarterClothing.Initial.json");
		SeedCatalog("Volia.StarterClothing.Varied.json");
	}

	public override void Down()
	{
		ExecuteSql($"""
			DO $$
			BEGIN
				IF EXISTS (SELECT 1 FROM {ClothingTableNames.Items})
					OR EXISTS (SELECT 1 FROM {ClothingTableNames.Outfits})
					OR EXISTS (SELECT 1 FROM {BackpackTableNames.Items}) THEN
					RAISE EXCEPTION 'Cannot roll back clothing schema while player clothing items, outfits, or backpacks exist.';
				END IF;
			END $$;
			""");

		DeleteTableIfExists(ClothingTableNames.Outfits);
		DeleteTableIfExists(BackpackTableNames.Items);
		DeleteTableIfExists(BackpackTableNames.ItemTemplates);
		DeleteTableIfExists(ClothingTableNames.Items);
		DeleteTableIfExists(ClothingTableNames.ItemTemplates);
	}

	private void SeedCatalog(string resourceName)
	{
		using Stream stream = typeof(CreateClothingMigration).Assembly.GetManifestResourceStream(resourceName)
			?? throw new InvalidOperationException($"Не знайдено ресурс каталогу {resourceName}.");
		using JsonDocument catalog = JsonDocument.Parse(stream);
		foreach (JsonElement item in catalog.RootElement.EnumerateArray())
		{
			var code = item.GetProperty("code").GetString()!;
			var weight = item.GetProperty("weightGrams").GetInt64();
			var type = item.GetProperty("type").GetInt32();
			var gender = item.GetProperty("gender").GetInt32();
			EnsureClothingItemTemplate(code, type, gender, weight);
		}
	}
}
