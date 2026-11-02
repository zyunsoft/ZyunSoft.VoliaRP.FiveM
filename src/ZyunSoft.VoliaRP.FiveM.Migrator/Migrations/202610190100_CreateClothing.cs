using System.Data;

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
		_ = Create.Table(ClothingTableNames.ItemTemplates)
			.WithColumn("code").AsString(128).NotNullable().PrimaryKey()
			.WithColumn("clothing_type").AsInt16().NotNullable()
			.WithColumn("gender").AsInt16().NotNullable();

		_ = Create.ForeignKey("fk_clothing_item_templates_inventory_template")
			.FromTable(ClothingTableNames.ItemTemplates).ForeignColumns("code")
			.ToTable(InventoryTableNames.ItemTemplates).PrimaryColumns("code");

		ExecuteSql($"""
			ALTER TABLE {ClothingTableNames.ItemTemplates}
			ADD CONSTRAINT ck_clothing_item_templates_type_supported CHECK (clothing_type BETWEEN 1 AND 15),
			ADD CONSTRAINT ck_clothing_item_templates_gender_supported CHECK (gender BETWEEN 0 AND 2),
			ADD CONSTRAINT ck_clothing_item_templates_code_non_empty CHECK (length(trim(code)) > 0);
			""");

		_ = Create.Table(ClothingTableNames.Items)
			.WithColumn("item_id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("code").AsString(128).NotNullable();

		_ = Create.ForeignKey("fk_clothing_items_template")
			.FromTable(ClothingTableNames.Items).ForeignColumns("code")
			.ToTable(ClothingTableNames.ItemTemplates).PrimaryColumns("code");

		_ = Create.ForeignKey("fk_clothing_items_inventory_item")
			.FromTable(ClothingTableNames.Items).ForeignColumns("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		_ = Create.Table(BackpackTableNames.ItemTemplates)
			.WithColumn("code").AsString(128).NotNullable().PrimaryKey()
			.WithColumn("default_type").AsInt16().NotNullable();

		_ = Create.ForeignKey("fk_backpack_item_templates_clothing_template")
			.FromTable(BackpackTableNames.ItemTemplates).ForeignColumns("code")
			.ToTable(ClothingTableNames.ItemTemplates).PrimaryColumns("code");

		ExecuteSql($"""
			ALTER TABLE {BackpackTableNames.ItemTemplates}
			ADD CONSTRAINT ck_backpack_item_templates_default_type CHECK (default_type BETWEEN 1 AND 3);
			""");

		_ = Create.Table(BackpackTableNames.Items)
			.WithColumn("item_id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("code").AsString(128).NotNullable()
			.WithColumn("type").AsInt16().NotNullable();

		_ = Create.ForeignKey("fk_backpack_items_template")
			.FromTable(BackpackTableNames.Items).ForeignColumns("code")
			.ToTable(BackpackTableNames.ItemTemplates).PrimaryColumns("code");

		_ = Create.ForeignKey("fk_backpack_items_inventory_item")
			.FromTable(BackpackTableNames.Items).ForeignColumns("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {BackpackTableNames.Items}
			ADD CONSTRAINT ck_backpack_items_type CHECK (type BETWEEN 1 AND 3);
			""");

		_ = Create.Table(ClothingTableNames.Outfits)
			.WithColumn("item_id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("name").AsString(64).NotNullable();

		_ = Create.ForeignKey("fk_clothing_outfits_inventory_item")
			.FromTable(ClothingTableNames.Outfits).ForeignColumns("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {ClothingTableNames.Outfits}
			ADD CONSTRAINT ck_clothing_outfits_name_non_empty CHECK (length(trim(name)) > 0);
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
