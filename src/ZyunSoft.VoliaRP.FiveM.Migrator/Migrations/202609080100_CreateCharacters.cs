using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common;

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
		CreateCharacterAppearanceTables();
		CreateCharacterAppearanceItemChanges();
		CreateCharacterForeignKey();
		CreateCharacterAppearanceForeignKeys();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteCharacterAppearanceTables();
		DeleteTableIfExists(CharacterTableNames.Characters);

		RemoveInventoryItemDefinitions(
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.ItemType),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Hair),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Beard),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Eyebrow),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Makeup),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Blush),
			new InventoryItemDefinitionKey(InventoryCodeValues.Character.Appearance.ItemTypes.Lipstick));

		RemoveInventoryTemplates(
			new InventoryTemplateKey(
				InventoryCodeValues.Character.OwnerType,
				InventoryCodeValues.Character.Inventories.Appearance));
	}

	private void SeedInventoryFoundation()
	{
		SeedInventoryTemplates(
			new InventoryTemplateSeed(
				InventoryCodeValues.Character.OwnerType,
				InventoryCodeValues.Character.Inventories.Appearance,
				64,
				null));

		SeedInventoryItemDefinitions(
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.ItemType,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Hair,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Beard,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Eyebrow,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Makeup,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Blush,
				0,
				false,
				1),
			new InventoryItemDefinitionSeed(
				InventoryCodeValues.Character.Appearance.ItemTypes.Lipstick,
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
			.WithColumn("last_name").AsString(128).NotNullable().WithDefaultValue("Шевченко")
			.WithColumn("gender")
				.AsCustom("smallint CHECK (gender IN (1, 2))")
				.NotNullable()
				.WithDefaultValue(1)
			.WithColumn("position_x")
				.AsCustom("double precision")
				.NotNullable()
				.WithDefaultValue(-1037.71)
			.WithColumn("position_y")
				.AsCustom("double precision")
				.NotNullable()
				.WithDefaultValue(-2737.46)
			.WithColumn("position_z")
				.AsCustom("double precision")
				.NotNullable()
				.WithDefaultValue(20.17)
			.WithColumn("position_heading")
				.AsCustom("double precision CHECK (position_heading >= 0 AND position_heading < 360)")
				.NotNullable()
				.WithDefaultValue(329.0)
			.WithColumn("eye_color_id")
				.AsCustom("smallint CHECK (eye_color_id BETWEEN 0 AND 31)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("chest_hair_style_id")
				.AsCustom("integer CHECK (chest_hair_style_id BETWEEN 0 AND 16 OR chest_hair_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("chest_hair_color_id")
				.AsCustom("smallint CHECK (chest_hair_color_id BETWEEN 0 AND 63)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("chest_hair_opacity")
				.AsCustom("double precision CHECK (chest_hair_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("ageing_style_id")
				.AsCustom("integer CHECK (ageing_style_id BETWEEN 0 AND 14 OR ageing_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("ageing_opacity")
				.AsCustom("double precision CHECK (ageing_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("blemish_style_id")
				.AsCustom("integer CHECK (blemish_style_id BETWEEN 0 AND 23 OR blemish_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("blemish_opacity")
				.AsCustom("double precision CHECK (blemish_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("complexion_style_id")
				.AsCustom("integer CHECK (complexion_style_id BETWEEN 0 AND 11 OR complexion_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("complexion_opacity")
				.AsCustom("double precision CHECK (complexion_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("sun_damage_style_id")
				.AsCustom("integer CHECK (sun_damage_style_id BETWEEN 0 AND 10 OR sun_damage_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("sun_damage_opacity")
				.AsCustom("double precision CHECK (sun_damage_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("mole_style_id")
				.AsCustom("integer CHECK (mole_style_id >= 0)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("mole_opacity")
				.AsCustom("double precision CHECK (mole_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
			.WithColumn("body_blemish_style_id")
				.AsCustom("integer CHECK (body_blemish_style_id BETWEEN 0 AND 11 OR body_blemish_style_id = 255)")
				.NotNullable()
				.WithDefaultValue(255)
			.WithColumn("body_blemish_opacity")
				.AsCustom("double precision CHECK (body_blemish_opacity BETWEEN 0 AND 1)")
				.NotNullable()
				.WithDefaultValue(0)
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

	private void CreateCharacterAppearanceTables()
	{
		CreateAppearanceTables(
			CharacterTableNames.HairDefinitions,
			"drawable_id integer NOT NULL CHECK (drawable_id >= 0), texture_id integer NOT NULL CHECK (texture_id >= 0)",
			CharacterTableNames.HairInstances,
			"primary_color smallint NOT NULL CHECK (primary_color BETWEEN 0 AND 63), highlight_color smallint NOT NULL CHECK (highlight_color BETWEEN 0 AND 63)");
		CreateAppearanceTables(
			CharacterTableNames.BeardDefinitions,
			"style_id integer NOT NULL CHECK (style_id >= 0)",
			CharacterTableNames.BeardInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
		CreateAppearanceTables(
			CharacterTableNames.EyebrowDefinitions,
			"style_id integer NOT NULL CHECK (style_id >= 0)",
			CharacterTableNames.EyebrowInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
		CreateAppearanceTables(
			CharacterTableNames.TattooDefinitions,
			"zone smallint NOT NULL CHECK (zone >= 0), overlay_id integer NOT NULL CHECK (overlay_id >= 0)",
			CharacterTableNames.TattooInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
		CreateAppearanceTables(
			CharacterTableNames.MakeupDefinitions,
			"style_id integer NOT NULL CHECK (style_id >= 0)",
			CharacterTableNames.MakeupInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
		CreateAppearanceTables(
			CharacterTableNames.BlushDefinitions,
			"style_id integer NOT NULL CHECK (style_id >= 0)",
			CharacterTableNames.BlushInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
		CreateAppearanceTables(
			CharacterTableNames.LipstickDefinitions,
			"style_id integer NOT NULL CHECK (style_id >= 0)",
			CharacterTableNames.LipstickInstances,
			"color_id smallint NOT NULL CHECK (color_id BETWEEN 0 AND 63), opacity double precision NOT NULL CHECK (opacity BETWEEN 0 AND 1)");
	}

	private void CreateCharacterAppearanceItemChanges()
	{
		if (Schema.Table(CharacterTableNames.AppearanceItemChanges).Exists())
		{
			return;
		}

		_ = Create.Table(CharacterTableNames.AppearanceItemChanges)
			.WithColumn("operation_id").AsGuid().NotNullable()
			.WithColumn("item_instance_id").AsInt64().NotNullable()
			.WithColumn("item_type").AsCustom("smallint CHECK (item_type > 0)").NotNullable()
			.WithColumn("previous_data").AsCustom("jsonb").Nullable()
			.WithColumn("current_data").AsCustom("jsonb").Nullable()
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
				.WithDefault(SystemMethods.CurrentUTCDateTime);

		_ = Create.PrimaryKey("pk_character_appearance_item_changes")
			.OnTable(CharacterTableNames.AppearanceItemChanges)
			.Columns("operation_id", "item_instance_id");

		_ = Create.Index("ix_character_appearance_item_changes_item_created_at")
			.OnTable(CharacterTableNames.AppearanceItemChanges)
			.OnColumn("item_instance_id").Ascending()
			.OnColumn("created_at").Ascending();
	}

	private void CreateAppearanceTables(
		string definitionTable,
		string definitionColumns,
		string instanceTable,
		string instanceColumns)
	{
		ExecuteSql($"""
			CREATE TABLE IF NOT EXISTS "{definitionTable}" (
				item_definition_id bigint NOT NULL PRIMARY KEY,
				collection_code varchar(100) NOT NULL DEFAULT 'base' CHECK (length(trim(collection_code)) > 0),
				{definitionColumns}
			);
			""");

		ExecuteSql($"""
			CREATE TABLE IF NOT EXISTS "{instanceTable}" (
				item_instance_id bigint NOT NULL PRIMARY KEY,
				{instanceColumns}
			);
			""");

		ExecuteSql($"""
			CREATE INDEX IF NOT EXISTS "ix_{definitionTable}_collection"
			ON "{definitionTable}" (collection_code);
			""");
	}

	private void CreateCharacterAppearanceForeignKeys()
	{
		CreateForeignKeyIfMissing(
			"fk_character_appearance_item_changes_operation",
			CharacterTableNames.AppearanceItemChanges,
			["operation_id"],
			InventoryTableNames.InventoryOperations,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_character_appearance_item_changes_item",
			CharacterTableNames.AppearanceItemChanges,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);

		CreateAppearanceForeignKeys("hair", CharacterTableNames.HairDefinitions, CharacterTableNames.HairInstances);
		CreateAppearanceForeignKeys("beard", CharacterTableNames.BeardDefinitions, CharacterTableNames.BeardInstances);
		CreateAppearanceForeignKeys("eyebrow", CharacterTableNames.EyebrowDefinitions, CharacterTableNames.EyebrowInstances);
		CreateAppearanceForeignKeys("tattoo", CharacterTableNames.TattooDefinitions, CharacterTableNames.TattooInstances);
		CreateAppearanceForeignKeys("makeup", CharacterTableNames.MakeupDefinitions, CharacterTableNames.MakeupInstances);
		CreateAppearanceForeignKeys("blush", CharacterTableNames.BlushDefinitions, CharacterTableNames.BlushInstances);
		CreateAppearanceForeignKeys("lipstick", CharacterTableNames.LipstickDefinitions, CharacterTableNames.LipstickInstances);
	}

	private void CreateAppearanceForeignKeys(
		string name,
		string definitionTable,
		string instanceTable)
	{
		CreateForeignKeyIfMissing(
			$"fk_character_{name}_definition",
			definitionTable,
			["item_definition_id"],
			InventoryTableNames.InventoryItemDefinitions,
			["id"]);

		CreateForeignKeyIfMissing(
			$"fk_character_{name}_instance",
			instanceTable,
			["item_instance_id"],
			InventoryTableNames.InventoryItemInstances,
			["id"]);
	}

	private void DeleteCharacterAppearanceTables()
	{
		DeleteTableIfExists(CharacterTableNames.AppearanceItemChanges);
		DeleteTableIfExists(CharacterTableNames.LipstickInstances);
		DeleteTableIfExists(CharacterTableNames.LipstickDefinitions);
		DeleteTableIfExists(CharacterTableNames.BlushInstances);
		DeleteTableIfExists(CharacterTableNames.BlushDefinitions);
		DeleteTableIfExists(CharacterTableNames.MakeupInstances);
		DeleteTableIfExists(CharacterTableNames.MakeupDefinitions);
		DeleteTableIfExists(CharacterTableNames.TattooInstances);
		DeleteTableIfExists(CharacterTableNames.TattooDefinitions);
		DeleteTableIfExists(CharacterTableNames.EyebrowInstances);
		DeleteTableIfExists(CharacterTableNames.EyebrowDefinitions);
		DeleteTableIfExists(CharacterTableNames.BeardInstances);
		DeleteTableIfExists(CharacterTableNames.BeardDefinitions);
		DeleteTableIfExists(CharacterTableNames.HairInstances);
		DeleteTableIfExists(CharacterTableNames.HairDefinitions);
	}
}
