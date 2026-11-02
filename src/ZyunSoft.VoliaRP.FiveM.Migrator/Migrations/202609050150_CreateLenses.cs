using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Lenses;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>Створює сховище визначень та предметів лінз.</summary>
[Migration(202609050150)]
public sealed class CreateLensesMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		_ = Create.Table(LensTableNames.ItemTemplates)
			.WithColumn("code").AsString(128).NotNullable().PrimaryKey()
			.WithColumn("eye_color_code").AsInt16().NotNullable();

		_ = Create.ForeignKey("fk_lens_item_templates_inventory_template")
			.FromTable(LensTableNames.ItemTemplates).ForeignColumns("code")
			.ToTable(InventoryTableNames.ItemTemplates).PrimaryColumns("code").OnDelete(Rule.Cascade);

		ExecuteSql($"""
			ALTER TABLE {LensTableNames.ItemTemplates}
			ADD CONSTRAINT ck_lens_item_templates_eye_color CHECK (eye_color_code BETWEEN 0 AND 31);
			""");

		_ = Create.Table(LensTableNames.Lenses)
			.WithColumn("item_id").AsGuid().NotNullable().PrimaryKey()
			.WithColumn("code").AsString(128).NotNullable()
			.WithColumn("expires_at").AsDateTimeOffset().NotNullable();

		_ = Create.ForeignKey("fk_lenses_template")
			.FromTable(LensTableNames.Lenses).ForeignColumns("code")
			.ToTable(LensTableNames.ItemTemplates).PrimaryColumns("code");

		_ = Create.ForeignKey("fk_lenses_inventory_item")
			.FromTable(LensTableNames.Lenses).ForeignColumns("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumns("id").OnDelete(Rule.Cascade);

		ExecuteSql($"""

			WITH lens_colors AS (
				SELECT generate_series(0, 31)::smallint AS eye_color_code
			), lens_codes AS (
				SELECT 'lens.eye-color.' || eye_color_code::text AS code, eye_color_code
				FROM lens_colors
			)
			INSERT INTO {InventoryTableNames.ItemTemplates} (code, weight_grams, maximum_stack_size)
			SELECT code, 1, 1 FROM lens_codes;

			INSERT INTO {LensTableNames.ItemTemplates} (code, eye_color_code)
			SELECT 'lens.eye-color.' || eye_color_code::text, eye_color_code
			FROM generate_series(0, 31) AS colors(eye_color_code);
			""");
	}

	/// <inheritdoc />
	public override void Down()
	{
		if (Schema.Table(LensTableNames.Lenses).Exists())
		{
			ExecuteSql($"DELETE FROM {InventoryTableNames.Items} WHERE id IN (SELECT item_id FROM {LensTableNames.Lenses});");
		}

		DeleteTableIfExists(LensTableNames.Lenses);
		DeleteTableIfExists(LensTableNames.ItemTemplates);
		ExecuteSql($"DELETE FROM {InventoryTableNames.ItemTemplates} WHERE code LIKE 'lens.eye-color.%';");
	}
}
