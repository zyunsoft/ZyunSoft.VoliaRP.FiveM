using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Clothing;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Users;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює персонажів із ключем «користувач + позиція» та таблиці одягу.
/// </summary>
[Migration(202609050200)]
public sealed class CreateCharactersMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		CreateCharacters();
		CreateClothingCatalogOptions();
		CreateWearableItems();
		CreateOutfits();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(CharacterTableNames.LegacyTattoos);
		DeleteTableIfExists(ClothingTableNames.Items);
		DeleteTableIfExists(ClothingTableNames.Outfits);
		DeleteTableIfExists(ClothingTableNames.CatalogOptions);
		DeleteTableIfExists("character_wearable_items");
		DeleteTableIfExists("character_outfits");
		DeleteTableIfExists("character_clothing_catalog_options");
		DeleteTableIfExists("character_appearance_catalog_options");
		DeleteTableIfExists(CharacterTableNames.Characters);
	}

	private void CreateCharacters()
	{
		if (Schema.Table(CharacterTableNames.Characters).Exists())
		{
			return;
		}

		_ = Create.Table(CharacterTableNames.Characters)
			.WithColumn("user_id").AsInt64().NotNullable()
			.WithColumn("slot").AsInt16().NotNullable()
			.WithColumn("first_name").AsString(64).NotNullable()
			.WithColumn("last_name").AsString(64).NotNullable()
			.WithColumn("gender").AsInt16().NotNullable()
			.WithColumn("status").AsInt16().NotNullable()
			.WithColumn("position_x").AsDouble().NotNullable()
			.WithColumn("position_y").AsDouble().NotNullable()
			.WithColumn("position_z").AsDouble().NotNullable()
			.WithColumn("position_heading").AsDouble().NotNullable()
			.WithColumn("appearance_head_shape_first_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_shape_second_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_shape_third_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_skin_first_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_skin_second_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_skin_third_id").AsInt32().NotNullable()
			.WithColumn("appearance_head_shape_mix").AsDouble().NotNullable()
			.WithColumn("appearance_head_skin_mix").AsDouble().NotNullable()
			.WithColumn("appearance_head_third_mix").AsDouble().NotNullable()
			.WithColumn("appearance_nose_width").AsDouble().NotNullable()
			.WithColumn("appearance_nose_peak_height").AsDouble().NotNullable()
			.WithColumn("appearance_nose_peak_length").AsDouble().NotNullable()
			.WithColumn("appearance_nose_bone_height").AsDouble().NotNullable()
			.WithColumn("appearance_nose_peak_lowering").AsDouble().NotNullable()
			.WithColumn("appearance_nose_bone_twist").AsDouble().NotNullable()
			.WithColumn("appearance_eyebrow_height").AsDouble().NotNullable()
			.WithColumn("appearance_eyebrow_depth").AsDouble().NotNullable()
			.WithColumn("appearance_cheekbone_height").AsDouble().NotNullable()
			.WithColumn("appearance_cheekbone_width").AsDouble().NotNullable()
			.WithColumn("appearance_cheeks_width").AsDouble().NotNullable()
			.WithColumn("appearance_eyes").AsDouble().NotNullable()
			.WithColumn("appearance_lips").AsDouble().NotNullable()
			.WithColumn("appearance_jaw_width").AsDouble().NotNullable()
			.WithColumn("appearance_jaw_height").AsDouble().NotNullable()
			.WithColumn("appearance_chin_length").AsDouble().NotNullable()
			.WithColumn("appearance_chin_position").AsDouble().NotNullable()
			.WithColumn("appearance_chin_width").AsDouble().NotNullable()
			.WithColumn("appearance_chin_shape").AsDouble().NotNullable()
			.WithColumn("appearance_neck_thickness").AsDouble().NotNullable()
			.WithColumn("appearance_eye_color_code").AsInt16().NotNullable()
			.WithColumn("appearance_hair_code").AsString(128).NotNullable()
			.WithColumn("appearance_hair_primary_color_code").AsInt16().NotNullable()
			.WithColumn("appearance_hair_highlight_color_code").AsInt16().NotNullable()
			.WithColumn("appearance_beard_code").AsString(128).Nullable()
			.WithColumn("appearance_beard_color_code").AsInt16().Nullable()
			.WithColumn("appearance_beard_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_beard_opacity").AsDouble().Nullable()
			.WithColumn("appearance_eyebrows_code").AsString(128).Nullable()
			.WithColumn("appearance_eyebrows_color_code").AsInt16().Nullable()
			.WithColumn("appearance_eyebrows_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_eyebrows_opacity").AsDouble().Nullable()
			.WithColumn("appearance_makeup_code").AsString(128).Nullable()
			.WithColumn("appearance_makeup_color_code").AsInt16().Nullable()
			.WithColumn("appearance_makeup_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_makeup_opacity").AsDouble().Nullable()
			.WithColumn("appearance_blush_code").AsString(128).Nullable()
			.WithColumn("appearance_blush_color_code").AsInt16().Nullable()
			.WithColumn("appearance_blush_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_blush_opacity").AsDouble().Nullable()
			.WithColumn("appearance_lipstick_code").AsString(128).Nullable()
			.WithColumn("appearance_lipstick_color_code").AsInt16().Nullable()
			.WithColumn("appearance_lipstick_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_lipstick_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_ageing_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_ageing_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_blemish_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_blemish_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_body_blemish_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_body_blemish_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_add_body_blemishes_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_add_body_blemishes_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_complexion_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_complexion_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_sun_damage_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_sun_damage_opacity").AsDouble().Nullable()
			.WithColumn("appearance_skin_mole_code").AsString(128).Nullable()
			.WithColumn("appearance_skin_mole_opacity").AsDouble().Nullable()
			.WithColumn("appearance_chest_hair_code").AsString(128).Nullable()
			.WithColumn("appearance_chest_hair_color_code").AsInt16().Nullable()
			.WithColumn("appearance_chest_hair_secondary_color_code").AsInt16().Nullable()
			.WithColumn("appearance_chest_hair_opacity").AsDouble().Nullable()
			.WithColumn("appearance_tattoo_codes").AsCustom("text[]").NotNullable().WithDefaultValue("{}")
			.WithColumn("created_at").AsDateTimeOffset().NotNullable()
			.WithColumn("updated_at").AsDateTimeOffset().NotNullable();

		_ = Create.PrimaryKey("pk_characters")
			.OnTable(CharacterTableNames.Characters)
			.Columns("user_id", "slot");

		_ = Create.ForeignKey("fk_characters_user")
			.FromTable(CharacterTableNames.Characters).ForeignColumn("user_id")
			.ToTable(UserTableNames.Users).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.Index("ix_characters_status")
			.OnTable(CharacterTableNames.Characters)
			.OnColumn("status").Ascending();

		ExecuteSql($"""
			ALTER TABLE {CharacterTableNames.Characters}
			ADD CONSTRAINT ck_characters_slot CHECK (slot IN (1, 2, 3)),
			ADD CONSTRAINT ck_characters_gender CHECK (gender IN (1, 2)),
			ADD CONSTRAINT ck_characters_status CHECK (status IN (1, 2)),
			ADD CONSTRAINT ck_characters_heading CHECK (position_heading >= 0 AND position_heading < 360),
			ADD CONSTRAINT ck_characters_appearance_indices CHECK (
				appearance_head_shape_first_id BETWEEN 0 AND 45
				AND appearance_head_shape_second_id BETWEEN 0 AND 45
				AND appearance_head_shape_third_id BETWEEN 0 AND 45
				AND appearance_head_skin_first_id BETWEEN 0 AND 45
				AND appearance_head_skin_second_id BETWEEN 0 AND 45
				AND appearance_head_skin_third_id BETWEEN 0 AND 45
			),
			ADD CONSTRAINT ck_characters_appearance_mixes CHECK (
				appearance_head_shape_mix BETWEEN 0 AND 1
				AND appearance_head_skin_mix BETWEEN 0 AND 1
				AND appearance_head_third_mix BETWEEN 0 AND 1
			),
			ADD CONSTRAINT ck_characters_appearance_face_features CHECK (
				appearance_nose_width BETWEEN -1 AND 1
				AND appearance_nose_peak_height BETWEEN -1 AND 1
				AND appearance_nose_peak_length BETWEEN -1 AND 1
				AND appearance_nose_bone_height BETWEEN -1 AND 1
				AND appearance_nose_peak_lowering BETWEEN -1 AND 1
				AND appearance_nose_bone_twist BETWEEN -1 AND 1
				AND appearance_eyebrow_height BETWEEN -1 AND 1
				AND appearance_eyebrow_depth BETWEEN -1 AND 1
				AND appearance_cheekbone_height BETWEEN -1 AND 1
				AND appearance_cheekbone_width BETWEEN -1 AND 1
				AND appearance_cheeks_width BETWEEN -1 AND 1
				AND appearance_eyes BETWEEN -1 AND 1
				AND appearance_lips BETWEEN -1 AND 1
				AND appearance_jaw_width BETWEEN -1 AND 1
				AND appearance_jaw_height BETWEEN -1 AND 1
				AND appearance_chin_length BETWEEN -1 AND 1
				AND appearance_chin_position BETWEEN -1 AND 1
				AND appearance_chin_width BETWEEN -1 AND 1
				AND appearance_chin_shape BETWEEN -1 AND 1
				AND appearance_neck_thickness BETWEEN -1 AND 1
			),
			ADD CONSTRAINT ck_characters_appearance_eye_color_code CHECK (appearance_eye_color_code BETWEEN 0 AND 31),
			ADD CONSTRAINT ck_characters_appearance_hair CHECK (
				length(trim(appearance_hair_code)) BETWEEN 1 AND 128
				AND appearance_hair_primary_color_code BETWEEN 0 AND 63
				AND appearance_hair_highlight_color_code BETWEEN 0 AND 63
			),
			ADD CONSTRAINT ck_characters_appearance_layers CHECK (
				(appearance_beard_code IS NULL AND appearance_beard_color_code IS NULL AND appearance_beard_secondary_color_code IS NULL AND appearance_beard_opacity IS NULL
					OR appearance_beard_code IS NOT NULL AND length(trim(appearance_beard_code)) BETWEEN 1 AND 128
					AND appearance_beard_color_code IS NOT NULL AND appearance_beard_color_code BETWEEN 0 AND 63
					AND appearance_beard_secondary_color_code IS NOT NULL AND appearance_beard_secondary_color_code BETWEEN 0 AND 63
					AND appearance_beard_opacity IS NOT NULL AND appearance_beard_opacity BETWEEN 0 AND 1)
				AND (appearance_eyebrows_code IS NULL AND appearance_eyebrows_color_code IS NULL AND appearance_eyebrows_secondary_color_code IS NULL AND appearance_eyebrows_opacity IS NULL
					OR appearance_eyebrows_code IS NOT NULL AND length(trim(appearance_eyebrows_code)) BETWEEN 1 AND 128
					AND appearance_eyebrows_color_code IS NOT NULL AND appearance_eyebrows_color_code BETWEEN 0 AND 63
					AND appearance_eyebrows_secondary_color_code IS NOT NULL AND appearance_eyebrows_secondary_color_code BETWEEN 0 AND 63
					AND appearance_eyebrows_opacity IS NOT NULL AND appearance_eyebrows_opacity BETWEEN 0 AND 1)
				AND (appearance_makeup_code IS NULL AND appearance_makeup_color_code IS NULL AND appearance_makeup_secondary_color_code IS NULL AND appearance_makeup_opacity IS NULL
					OR appearance_makeup_code IS NOT NULL AND length(trim(appearance_makeup_code)) BETWEEN 1 AND 128
					AND appearance_makeup_color_code IS NOT NULL AND appearance_makeup_color_code BETWEEN 0 AND 63
					AND appearance_makeup_secondary_color_code IS NOT NULL AND appearance_makeup_secondary_color_code BETWEEN 0 AND 63
					AND appearance_makeup_opacity IS NOT NULL AND appearance_makeup_opacity BETWEEN 0 AND 1)
				AND (appearance_blush_code IS NULL AND appearance_blush_color_code IS NULL AND appearance_blush_secondary_color_code IS NULL AND appearance_blush_opacity IS NULL
					OR appearance_blush_code IS NOT NULL AND length(trim(appearance_blush_code)) BETWEEN 1 AND 128
					AND appearance_blush_color_code IS NOT NULL AND appearance_blush_color_code BETWEEN 0 AND 63
					AND appearance_blush_secondary_color_code IS NOT NULL AND appearance_blush_secondary_color_code BETWEEN 0 AND 63
					AND appearance_blush_opacity IS NOT NULL AND appearance_blush_opacity BETWEEN 0 AND 1)
				AND (appearance_lipstick_code IS NULL AND appearance_lipstick_color_code IS NULL AND appearance_lipstick_secondary_color_code IS NULL AND appearance_lipstick_opacity IS NULL
					OR appearance_lipstick_code IS NOT NULL AND length(trim(appearance_lipstick_code)) BETWEEN 1 AND 128
					AND appearance_lipstick_color_code IS NOT NULL AND appearance_lipstick_color_code BETWEEN 0 AND 63
					AND appearance_lipstick_secondary_color_code IS NOT NULL AND appearance_lipstick_secondary_color_code BETWEEN 0 AND 63
					AND appearance_lipstick_opacity IS NOT NULL AND appearance_lipstick_opacity BETWEEN 0 AND 1)
				AND (appearance_chest_hair_code IS NULL AND appearance_chest_hair_color_code IS NULL AND appearance_chest_hair_secondary_color_code IS NULL AND appearance_chest_hair_opacity IS NULL
					OR appearance_chest_hair_code IS NOT NULL AND length(trim(appearance_chest_hair_code)) BETWEEN 1 AND 128
					AND appearance_chest_hair_color_code IS NOT NULL AND appearance_chest_hair_color_code BETWEEN 0 AND 63
					AND appearance_chest_hair_secondary_color_code IS NOT NULL AND appearance_chest_hair_secondary_color_code BETWEEN 0 AND 63
					AND appearance_chest_hair_opacity IS NOT NULL AND appearance_chest_hair_opacity BETWEEN 0 AND 1)
			),
			ADD CONSTRAINT ck_characters_appearance_skin_layers CHECK (
				(appearance_skin_ageing_code IS NULL AND appearance_skin_ageing_opacity IS NULL
					OR appearance_skin_ageing_code IS NOT NULL AND length(trim(appearance_skin_ageing_code)) BETWEEN 1 AND 128
					AND appearance_skin_ageing_opacity IS NOT NULL AND appearance_skin_ageing_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_blemish_code IS NULL AND appearance_skin_blemish_opacity IS NULL
					OR appearance_skin_blemish_code IS NOT NULL AND length(trim(appearance_skin_blemish_code)) BETWEEN 1 AND 128
					AND appearance_skin_blemish_opacity IS NOT NULL AND appearance_skin_blemish_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_body_blemish_code IS NULL AND appearance_skin_body_blemish_opacity IS NULL
					OR appearance_skin_body_blemish_code IS NOT NULL AND length(trim(appearance_skin_body_blemish_code)) BETWEEN 1 AND 128
					AND appearance_skin_body_blemish_opacity IS NOT NULL AND appearance_skin_body_blemish_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_add_body_blemishes_code IS NULL AND appearance_skin_add_body_blemishes_opacity IS NULL
					OR appearance_skin_add_body_blemishes_code IS NOT NULL AND length(trim(appearance_skin_add_body_blemishes_code)) BETWEEN 1 AND 128
					AND appearance_skin_add_body_blemishes_opacity IS NOT NULL AND appearance_skin_add_body_blemishes_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_complexion_code IS NULL AND appearance_skin_complexion_opacity IS NULL
					OR appearance_skin_complexion_code IS NOT NULL AND length(trim(appearance_skin_complexion_code)) BETWEEN 1 AND 128
					AND appearance_skin_complexion_opacity IS NOT NULL AND appearance_skin_complexion_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_sun_damage_code IS NULL AND appearance_skin_sun_damage_opacity IS NULL
					OR appearance_skin_sun_damage_code IS NOT NULL AND length(trim(appearance_skin_sun_damage_code)) BETWEEN 1 AND 128
					AND appearance_skin_sun_damage_opacity IS NOT NULL AND appearance_skin_sun_damage_opacity BETWEEN 0 AND 1)
				AND (appearance_skin_mole_code IS NULL AND appearance_skin_mole_opacity IS NULL
					OR appearance_skin_mole_code IS NOT NULL AND length(trim(appearance_skin_mole_code)) BETWEEN 1 AND 128
					AND appearance_skin_mole_opacity IS NOT NULL AND appearance_skin_mole_opacity BETWEEN 0 AND 1)
			);
			""");
	}

	private void CreateClothingCatalogOptions()
	{
		if (Schema.Table(ClothingTableNames.CatalogOptions).Exists())
		{
			return;
		}

		_ = Create.Table(ClothingTableNames.CatalogOptions)
			.WithColumn("id").AsInt64().PrimaryKey().Identity()
			.WithColumn("type").AsInt16().NotNullable()
			.WithColumn("code").AsString(128).NotNullable()
			.WithColumn("name").AsString(128).NotNullable()
			.WithColumn("collection_code").AsString(100).NotNullable()
			.WithColumn("data").AsCustom("jsonb").NotNullable()
			.WithColumn("is_enabled").AsBoolean().NotNullable().WithDefaultValue(true);

		_ = Create.Index("ux_clothing_catalog_options_type_collection_code")
			.OnTable(ClothingTableNames.CatalogOptions)
			.OnColumn("type").Ascending()
			.OnColumn("collection_code").Ascending()
			.OnColumn("code").Ascending()
			.WithOptions().Unique();

		_ = Create.Index("ix_clothing_catalog_options_type_id")
			.OnTable(ClothingTableNames.CatalogOptions)
			.OnColumn("type").Ascending()
			.OnColumn("id").Ascending();

		ExecuteSql($"""
			ALTER TABLE {ClothingTableNames.CatalogOptions}
			ADD CONSTRAINT ck_clothing_catalog_options_type CHECK (type BETWEEN 1 AND 15),
			ADD CONSTRAINT ck_clothing_catalog_options_code CHECK (length(trim(code)) > 0),
			ADD CONSTRAINT ck_clothing_catalog_options_name CHECK (length(trim(name)) > 0),
			ADD CONSTRAINT ck_clothing_catalog_options_data_object CHECK (jsonb_typeof(data) = 'object');
			""");
	}

	private void CreateOutfits()
	{
		if (Schema.Table(ClothingTableNames.Outfits).Exists())
		{
			return;
		}

		_ = Create.Table(ClothingTableNames.Outfits)
			.WithColumn("item_id").AsInt64().NotNullable().PrimaryKey()
			.WithColumn("name").AsString(64).NotNullable();

		CreateForeignKeyIfMissing(
			"fk_clothing_outfits_inventory_item",
			ClothingTableNames.Outfits,
			["item_id"],
			InventoryTableNames.Items,
			["id"]);

		ExecuteSql($"""
			ALTER TABLE {ClothingTableNames.Outfits}
			ADD CONSTRAINT ck_clothing_outfits_name CHECK (length(trim(name)) BETWEEN 1 AND 64);
			""");
	}

	private void CreateWearableItems()
	{
		if (Schema.Table(ClothingTableNames.Items).Exists())
		{
			return;
		}

		_ = Create.Table(ClothingTableNames.Items)
			.WithColumn("item_id").AsInt64().NotNullable().PrimaryKey()
			.WithColumn("catalog_type").AsInt16().NotNullable()
			.WithColumn("collection_code").AsString(100).NotNullable()
			.WithColumn("catalog_code").AsString(128).NotNullable()
			.WithColumn("variation_code").AsString(64).Nullable();

		CreateForeignKeyIfMissing(
			"fk_clothing_items_inventory_item",
			ClothingTableNames.Items,
			["item_id"],
			InventoryTableNames.Items,
			["id"]);

		CreateForeignKeyIfMissing(
			"fk_clothing_items_catalog_option",
			ClothingTableNames.Items,
			["catalog_type", "collection_code", "catalog_code"],
			ClothingTableNames.CatalogOptions,
			["type", "collection_code", "code"]);

		ExecuteSql($"""
			ALTER TABLE {ClothingTableNames.Items}
			ADD CONSTRAINT ck_clothing_items_catalog_type CHECK (catalog_type BETWEEN 1 AND 15),
			ADD CONSTRAINT ck_clothing_items_variation
				CHECK (variation_code IS NULL OR length(trim(variation_code)) BETWEEN 1 AND 64);
			""");
	}
}
