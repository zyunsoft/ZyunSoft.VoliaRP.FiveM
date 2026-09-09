using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює типізовані дані персонажа та базові seed-дані для його інвентарів.
/// </summary>
[Migration(202609080100)]
public sealed class CreateCharactersMigration : InventoryMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		SeedInventoryFoundation();
		CreateCharacters();
		CreateCharacterForeignKey();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(CharacterTableNames.Characters);

		RemoveInventoryItemDefinitions(new InventoryItemDefinitionKey("character"));

		RemoveInventoryTemplates(
			new InventoryTemplateKey(
				InventorySeedValues.UserOwnerType,
				InventorySeedValues.PrimaryInventoryType),
			new InventoryTemplateKey(
				InventorySeedValues.CharacterOwnerType,
				InventorySeedValues.AppearanceInventoryType),
			new InventoryTemplateKey(
				InventorySeedValues.ItemOwnerType,
				InventorySeedValues.NestedInventoryType));
	}

	private void SeedInventoryFoundation()
	{
		SeedInventoryTemplates(
			new InventoryTemplateSeed(
				InventorySeedValues.UserOwnerType,
				InventorySeedValues.PrimaryInventoryType,
				64,
				null),
			new InventoryTemplateSeed(
				InventorySeedValues.CharacterOwnerType,
				InventorySeedValues.AppearanceInventoryType,
				64,
				null),
			new InventoryTemplateSeed(
				InventorySeedValues.ItemOwnerType,
				InventorySeedValues.NestedInventoryType,
				null,
				null));

		SeedInventoryItemDefinitions(
			new InventoryItemDefinitionSeed(
				"character",
				InventorySeedValues.CharacterItemType,
				0,
				false,
				1));
	}

	private void CreateCharacters()
	{
		if (Schema.Table(CharacterTableNames.Characters).Exists())
		{
			return;
		}

		_ = Create.Table(CharacterTableNames.Characters)
			.WithColumn("item_instance_id").AsInt64().NotNullable().PrimaryKey()
			.WithColumn("status")
				.AsCustom("smallint CHECK (status IN (1, 2, 3))")
				.NotNullable()
			.WithColumn("first_name").AsString(128).NotNullable().WithDefaultValue("Ім’я")
			.WithColumn("last_name").AsString(128).NotNullable().WithDefaultValue("Прізвище")
			.WithColumn("gender")
				.AsCustom("smallint CHECK (gender IN (1, 2))")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("head_blend_shape_first")
				.AsCustom("smallint CHECK (head_blend_shape_first BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_shape_second")
				.AsCustom("smallint CHECK (head_blend_shape_second BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_shape_third")
				.AsCustom("smallint CHECK (head_blend_shape_third BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_skin_first")
				.AsCustom("smallint CHECK (head_blend_skin_first BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_skin_second")
				.AsCustom("smallint CHECK (head_blend_skin_second BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_skin_third")
				.AsCustom("smallint CHECK (head_blend_skin_third BETWEEN 0 AND 45)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_shape_mix")
				.AsCustom("double precision CHECK (head_blend_shape_mix BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_skin_mix")
				.AsCustom("double precision CHECK (head_blend_skin_mix BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("head_blend_third_mix")
				.AsCustom("double precision CHECK (head_blend_third_mix BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_width")
				.AsCustom("double precision CHECK (face_nose_width BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_peak_height")
				.AsCustom("double precision CHECK (face_nose_peak_height BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_peak_length")
				.AsCustom("double precision CHECK (face_nose_peak_length BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_bone_height")
				.AsCustom("double precision CHECK (face_nose_bone_height BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_peak_lowering")
				.AsCustom("double precision CHECK (face_nose_peak_lowering BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_nose_bone_twist")
				.AsCustom("double precision CHECK (face_nose_bone_twist BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_eyebrow_height")
				.AsCustom("double precision CHECK (face_eyebrow_height BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_eyebrow_depth")
				.AsCustom("double precision CHECK (face_eyebrow_depth BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_cheekbone_height")
				.AsCustom("double precision CHECK (face_cheekbone_height BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_cheekbone_width")
				.AsCustom("double precision CHECK (face_cheekbone_width BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_cheeks_width")
				.AsCustom("double precision CHECK (face_cheeks_width BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_eyes")
				.AsCustom("double precision CHECK (face_eyes BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_lips")
				.AsCustom("double precision CHECK (face_lips BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_jaw_width")
				.AsCustom("double precision CHECK (face_jaw_width BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_jaw_height")
				.AsCustom("double precision CHECK (face_jaw_height BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_chin_length")
				.AsCustom("double precision CHECK (face_chin_length BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_chin_position")
				.AsCustom("double precision CHECK (face_chin_position BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_chin_width")
				.AsCustom("double precision CHECK (face_chin_width BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_chin_shape")
				.AsCustom("double precision CHECK (face_chin_shape BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("face_neck_thickness")
				.AsCustom("double precision CHECK (face_neck_thickness BETWEEN -1 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime)
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);
	}

	private void CreateCharacterForeignKey()
	{
		CreateForeignKeyIfMissing(
			"fk_characters_item_instance",
			CharacterTableNames.Characters,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);
	}
}
