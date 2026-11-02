using System.Data;

using FluentMigrator;

using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;

/// <summary>
/// Створює специфічні дані персонажів, ідентифікованих предметами інвентаря.
/// </summary>
[Migration(202609050200)]
public sealed class CreateCharactersMigration : DatabaseMigration
{
	/// <inheritdoc />
	public override void Up()
	{
		CreateCharacters();
		CreateSessions();
		CreateDamageHistory();
	}

	/// <inheritdoc />
	public override void Down()
	{
		DeleteTableIfExists(CharacterTableNames.DamageEvents);
		DeleteTableIfExists(CharacterTableNames.Sessions);
		DeleteTableIfExists(CharacterTableNames.Characters);
	}

	private void CreateCharacters()
	{
		if (Schema.Table(CharacterTableNames.Characters).Exists())
		{
			return;
		}

		_ = Create.Table(CharacterTableNames.Characters)
			.WithColumn("item_id").AsGuid().NotNullable()
			.WithColumn("first_name").AsString(64).NotNullable()
			.WithColumn("last_name").AsString(64).NotNullable()
			.WithColumn("date_of_birth").AsDate().NotNullable()
				.WithDefaultValue(RawSql.Insert("(CURRENT_DATE - INTERVAL '25 years')::date"))
			.WithColumn("gender").AsInt16().NotNullable()
			.WithColumn("status").AsInt16().NotNullable()
			.WithColumn("position_x").AsDouble().NotNullable()
			.WithColumn("position_y").AsDouble().NotNullable()
			.WithColumn("position_z").AsDouble().NotNullable()
			.WithColumn("position_heading").AsDouble().NotNullable()
			.WithColumn("health_percent").AsDouble().NotNullable().WithDefaultValue(100)
			.WithColumn("injury_version").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("injury_sequence").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("injury_phase").AsInt16().NotNullable().WithDefaultValue(0)
			.WithColumn("injury_last_damage_id").AsGuid().Nullable()
			.WithColumn("injury_last_damage_at").AsInt64().Nullable()
			.WithColumn("injury_episode_id").AsString(96).Nullable()
			.WithColumn("injury_started_at").AsInt64().Nullable()
			.WithColumn("injury_deadline").AsInt64().Nullable()
			.WithColumn("injury_history_from").AsInt64().Nullable()
			.WithColumn("injury_consciousness").AsCustom("real").Nullable()
			.WithColumn("injury_initial_damage_id").AsGuid().Nullable()
			.WithColumn("injury_terminal_damage_id").AsGuid().Nullable()
			.WithColumn("injury_completed_at").AsInt64().Nullable()
			.WithColumn("injury_care_retry_at").AsInt64().Nullable()
			.WithColumn("injury_recovery_mode").AsInt16().NotNullable().WithDefaultValue(0)
			.WithColumn("injury_recovery_health_percent").AsDouble().Nullable()
			.WithColumn("injury_recovery_x").AsDouble().Nullable()
			.WithColumn("injury_recovery_y").AsDouble().Nullable()
			.WithColumn("injury_recovery_z").AsDouble().Nullable()
			.WithColumn("injury_recovery_heading").AsDouble().Nullable()
			.WithColumn("state_observed_at").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("position_observed_at").AsInt64().NotNullable().WithDefaultValue(0)
			.WithColumn("equipped_item_return_slot").AsInt32().Nullable()
			.WithColumn("settings").AsCustom("jsonb").NotNullable().WithDefaultValue("{}")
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
			.Column("item_id");

		_ = Create.ForeignKey("fk_characters_inventory_item")
			.FromTable(CharacterTableNames.Characters).ForeignColumn("item_id")
			.ToTable(InventoryTableNames.Items).PrimaryColumn("id").OnDelete(Rule.Cascade);

		_ = Create.Index("ix_characters_status")
			.OnTable(CharacterTableNames.Characters)
			.OnColumn("status").Ascending();

		ExecuteSql($"""
			ALTER TABLE {CharacterTableNames.Characters}
			ADD CONSTRAINT ck_characters_health CHECK (health_percent BETWEEN 0 AND 100),
			ADD CONSTRAINT ck_characters_state_observed_at CHECK (state_observed_at >= 0),
			ADD CONSTRAINT ck_characters_injury_fields CHECK (
				injury_version >= 0 AND injury_sequence >= 0 AND injury_phase BETWEEN 0 AND 3
				AND injury_recovery_mode BETWEEN 0 AND 5
				AND ((injury_last_damage_id IS NULL) = (injury_last_damage_at IS NULL))
				AND (injury_last_damage_at IS NULL OR injury_last_damage_at > 0)
				AND (
					(injury_phase = 0 AND injury_episode_id IS NULL AND injury_started_at IS NULL AND injury_deadline IS NULL
					 AND injury_history_from IS NULL AND injury_consciousness IS NULL AND injury_initial_damage_id IS NULL
					 AND injury_terminal_damage_id IS NULL AND injury_completed_at IS NULL AND injury_care_retry_at IS NULL
					 AND injury_recovery_mode = 0 AND injury_recovery_health_percent IS NULL)
					OR (injury_phase IN (1, 2, 3) AND injury_episode_id IS NOT NULL AND length(trim(injury_episode_id)) > 0
					 AND injury_started_at IS NOT NULL AND injury_started_at > 0 AND injury_deadline IS NOT NULL AND injury_deadline >= injury_started_at
					 AND injury_history_from IS NOT NULL AND injury_history_from > 0 AND injury_history_from <= injury_started_at
					 AND injury_consciousness IS NOT NULL AND injury_consciousness BETWEEN 0 AND 100 AND injury_initial_damage_id IS NOT NULL
					 AND (injury_care_retry_at IS NULL OR injury_care_retry_at >= injury_started_at)
					 AND ((injury_phase = 1 AND injury_recovery_mode = 0 AND injury_completed_at IS NULL AND injury_recovery_health_percent IS NULL)
					  OR (injury_phase IN (2, 3) AND injury_recovery_mode BETWEEN 1 AND 5 AND injury_completed_at IS NOT NULL
					   AND injury_completed_at >= injury_started_at AND injury_recovery_health_percent IS NOT NULL AND injury_recovery_health_percent > 0 AND injury_recovery_health_percent <= 100)))
				)
				AND ((injury_recovery_x IS NULL AND injury_recovery_y IS NULL AND injury_recovery_z IS NULL AND injury_recovery_heading IS NULL
				      AND NOT (injury_phase IN (2,3) AND injury_recovery_mode IN (1,2,3)))
				 OR (injury_phase IN (2,3) AND injury_recovery_x IS NOT NULL AND injury_recovery_y IS NOT NULL AND injury_recovery_z IS NOT NULL
				     AND injury_recovery_heading IS NOT NULL AND injury_recovery_x BETWEEN -20000 AND 20000 AND injury_recovery_y BETWEEN -20000 AND 20000
				     AND injury_recovery_z BETWEEN -3000 AND 3000 AND injury_recovery_heading >= 0 AND injury_recovery_heading < 360))
			),
			ADD CONSTRAINT ck_characters_gender CHECK (gender IN (1, 2)),
			ADD CONSTRAINT ck_characters_status CHECK (status IN (1, 2)),
			ADD CONSTRAINT ck_characters_heading CHECK (position_heading >= 0 AND position_heading < 360),
			ADD CONSTRAINT ck_characters_position_observed_at CHECK (position_observed_at >= 0),
			ADD CONSTRAINT ck_characters_equipped_item_return_slot CHECK (
				equipped_item_return_slot IS NULL OR equipped_item_return_slot BETWEEN 5 AND 19
			),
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
	private void CreateSessions()
	{
		if (Schema.Table(CharacterTableNames.Sessions).Exists())
		{
			return;
		}

		_ = Create.Table(CharacterTableNames.Sessions)
			.WithColumn("session_id").AsString(128).NotNullable()
			.WithColumn("character_id").AsGuid().NotNullable()
			.WithColumn("player_id").AsInt32().NotNullable()
			.WithColumn("started_at").AsInt64().NotNullable()
			.WithColumn("last_seen_at").AsInt64().NotNullable()
			.WithColumn("ended_at").AsInt64().Nullable();
		_ = Create.PrimaryKey("pk_character_sessions").OnTable(CharacterTableNames.Sessions).Column("session_id");
		_ = Create.ForeignKey("fk_character_sessions_character").FromTable(CharacterTableNames.Sessions).ForeignColumn("character_id")
		 .ToTable(CharacterTableNames.Characters).PrimaryColumn("item_id").OnDelete(Rule.None);
		_ = Create.Index("ix_character_sessions_player_time").OnTable(CharacterTableNames.Sessions)
		 .OnColumn("player_id").Ascending().OnColumn("started_at").Descending();
		_ = Create.Index("ix_character_sessions_character_time").OnTable(CharacterTableNames.Sessions)
		 .OnColumn("character_id").Ascending().OnColumn("started_at").Descending();
		ExecuteSql($"""
			ALTER TABLE {CharacterTableNames.Sessions}
			ADD CONSTRAINT ck_character_sessions_identity CHECK (length(trim(session_id)) > 0 AND player_id > 0),
			ADD CONSTRAINT ck_character_sessions_interval CHECK (started_at > 0 AND last_seen_at >= started_at AND (ended_at IS NULL OR ended_at >= last_seen_at));
			""");
	}

	private void CreateDamageHistory()
	{
		if (Schema.Table(CharacterTableNames.DamageEvents).Exists())
		{
			return;
		}

		// Evidence keeps stable character IDs even after the game entities are removed.
		_ = Create.Table(CharacterTableNames.DamageEvents)
			.WithColumn("id").AsGuid().NotNullable()
			.WithColumn("victim_id").AsGuid().NotNullable()
			.WithColumn("attacker_id").AsGuid().Nullable()
			.WithColumn("victim_session").AsString(128).Nullable()
			.WithColumn("attacker_session").AsString(128).Nullable()
			.WithColumn("victim_player_id").AsInt32().NotNullable()
			.WithColumn("attacker_player_id").AsInt32().Nullable()
			.WithColumn("occurred_at").AsInt64().NotNullable()
			.WithColumn("ordinal").AsInt64().NotNullable()
			.WithColumn("kind").AsInt16().NotNullable()
			.WithColumn("cause").AsInt16().NotNullable()
			.WithColumn("cause_key").AsString(64).Nullable()
			.WithColumn("health_delta").AsCustom("real").NotNullable()
			.WithColumn("armour_delta").AsCustom("real").NotNullable()
			.WithColumn("weapon_hash").AsInt64().Nullable()
			.WithColumn("bone").AsInt32().Nullable()
			.WithColumn("attribution").AsInt16().NotNullable()
			.WithColumn("confidence").AsInt16().NotNullable()
			.WithColumn("resolution").AsInt16().NotNullable()
			.WithColumn("dimension").AsInt32().NotNullable()
			.WithColumn("x").AsCustom("real").NotNullable()
			.WithColumn("y").AsCustom("real").NotNullable()
			.WithColumn("z").AsCustom("real").NotNullable()
			.WithColumn("attacker_x").AsCustom("real").Nullable()
			.WithColumn("attacker_y").AsCustom("real").Nullable()
			.WithColumn("attacker_z").AsCustom("real").Nullable()
			.WithColumn("vehicle_model").AsInt64().Nullable()
			.WithColumn("vehicle_network_id").AsInt32().Nullable()
			.WithColumn("source_label").AsString(160).Nullable()
			.WithColumn("episode_id").AsString(96).Nullable()
			.WithColumn("related_damage_id").AsGuid().Nullable()
			.WithColumn("contributors").AsCustom("jsonb").Nullable()
			.WithColumn("fingerprint").AsBinary(32).NotNullable();
		_ = Create.PrimaryKey("pk_character_damage_events")
			.OnTable(CharacterTableNames.DamageEvents).Column("id");
		_ = Create.Index("ix_character_damage_victim_time")
			.OnTable(CharacterTableNames.DamageEvents)
			.OnColumn("victim_id").Ascending().OnColumn("occurred_at").Descending()
			.OnColumn("ordinal").Descending().OnColumn("id").Descending();
		_ = Create.Index("ix_character_damage_attacker_time")
			.OnTable(CharacterTableNames.DamageEvents)
			.OnColumn("attacker_id").Ascending().OnColumn("occurred_at").Descending();
		_ = Create.Index("ix_character_damage_player_time")
			.OnTable(CharacterTableNames.DamageEvents)
			.OnColumn("victim_player_id").Ascending().OnColumn("occurred_at").Descending();
		_ = Create.Index("ix_character_damage_time")
			.OnTable(CharacterTableNames.DamageEvents).OnColumn("occurred_at").Descending();
		ExecuteSql($"""
			ALTER TABLE {CharacterTableNames.DamageEvents}
			ADD CONSTRAINT ck_character_damage_event CHECK (kind BETWEEN 1 AND 4 AND ordinal > 0 AND occurred_at > 0
				 AND victim_player_id > 0 AND (attacker_player_id IS NULL OR attacker_player_id > 0)
				 AND ((attacker_id IS NULL) = (attacker_player_id IS NULL))
				 AND health_delta BETWEEN 0 AND 1000 AND armour_delta BETWEEN 0 AND 1000
				 AND dimension >= 0 AND x BETWEEN -20000 AND 20000 AND y BETWEEN -20000 AND 20000 AND z BETWEEN -3000 AND 3000
				 AND (cause BETWEEN 0 AND 17 OR cause=255) AND ((cause=255) = (cause_key IS NOT NULL))
				 AND (contributors IS NULL OR (jsonb_typeof(contributors)='array' AND jsonb_array_length(contributors) BETWEEN 2 AND 4096))
				 AND attribution BETWEEN 0 AND 6 AND confidence BETWEEN 0 AND 5 AND resolution BETWEEN 0 AND 5
				 AND (weapon_hash IS NULL OR weapon_hash BETWEEN 1 AND 4294967295)
				 AND (vehicle_model IS NULL OR vehicle_model BETWEEN 0 AND 4294967295)
				 AND (bone IS NULL OR bone BETWEEN 0 AND 65535) AND octet_length(fingerprint)=32);
			""");
	}
}
