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
		ExecuteSql($"""
			CREATE TABLE {LensTableNames.ItemTemplates} (
				code varchar(128) PRIMARY KEY,
				eye_color_code smallint NOT NULL,
				CONSTRAINT ck_lens_item_templates_eye_color CHECK (eye_color_code BETWEEN 0 AND 31),
				CONSTRAINT fk_lens_item_templates_inventory_template FOREIGN KEY (code)
					REFERENCES {InventoryTableNames.ItemTemplates} (code) ON DELETE CASCADE
			);

			CREATE TABLE {LensTableNames.Lenses} (
				item_id uuid PRIMARY KEY,
				code varchar(128) NOT NULL,
				expires_at timestamptz NOT NULL,
				CONSTRAINT fk_lenses_template FOREIGN KEY (code)
					REFERENCES {LensTableNames.ItemTemplates} (code),
				CONSTRAINT fk_lenses_inventory_item FOREIGN KEY (item_id)
					REFERENCES {InventoryTableNames.Items} (id) ON DELETE CASCADE
			);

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
