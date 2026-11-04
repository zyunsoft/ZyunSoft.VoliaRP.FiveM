namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Characters;

/// <summary>Administrative evidence; child facts expire together with their event.</summary>
internal static class CharacterDamageHistorySchema
{
	internal const string CreateSql = """
	CREATE TABLE character_damage_events (
		id uuid PRIMARY KEY, victim_id uuid NOT NULL, victim_player_id integer NOT NULL CHECK(victim_player_id>0),
		victim_session varchar(128), occurred_at bigint NOT NULL CHECK(occurred_at>0), ordinal bigint NOT NULL CHECK(ordinal>0),
		kind smallint NOT NULL CHECK(kind BETWEEN 1 AND 4),
		dimension integer NOT NULL CHECK(dimension>=0),
		x real NOT NULL CHECK(x BETWEEN -20000 AND 20000), y real NOT NULL CHECK(y BETWEEN -20000 AND 20000), z real NOT NULL CHECK(z BETWEEN -3000 AND 3000),
		cause smallint NOT NULL CHECK(cause BETWEEN 0 AND 17 OR cause=255), cause_key varchar(64),
		attribution smallint NOT NULL CHECK(attribution BETWEEN 0 AND 6), confidence smallint NOT NULL CHECK(confidence BETWEEN 0 AND 5),
		weapon_hash bigint CHECK(weapon_hash BETWEEN 1 AND 4294967295), bone integer CHECK(bone BETWEEN 0 AND 65535),
		vehicle_model bigint CHECK(vehicle_model BETWEEN 0 AND 4294967295), vehicle_network_id integer CHECK(vehicle_network_id>0), source_label varchar(160),
		fingerprint bytea NOT NULL CHECK(octet_length(fingerprint)=32),
		CHECK((cause=255)=(cause_key IS NOT NULL))
	);
	CREATE INDEX ix_character_damage_victim_time ON character_damage_events(victim_id,occurred_at DESC,ordinal DESC,id DESC);
	CREATE INDEX ix_character_damage_player_time ON character_damage_events(victim_player_id,occurred_at DESC);
	CREATE INDEX ix_character_damage_time ON character_damage_events(occurred_at);
	CREATE TABLE character_damage_details (
		event_id uuid PRIMARY KEY REFERENCES character_damage_events(id) ON DELETE CASCADE,
		health_delta real NOT NULL CHECK(health_delta BETWEEN 0 AND 1000),
		armour_delta real NOT NULL CHECK(armour_delta BETWEEN 0 AND 1000)
	);
	CREATE TABLE character_damage_transitions (
		event_id uuid PRIMARY KEY REFERENCES character_damage_events(id) ON DELETE CASCADE,
		episode_id varchar(96) NOT NULL CHECK(length(trim(episode_id))>0),
		resolution smallint NOT NULL CHECK(resolution BETWEEN 0 AND 5),
		related_damage_id uuid
	);
	CREATE INDEX ix_character_damage_episode ON character_damage_transitions(episode_id);
	CREATE TABLE character_damage_participants (
		event_id uuid NOT NULL REFERENCES character_damage_events(id) ON DELETE CASCADE,
		ordinal integer NOT NULL CHECK(ordinal>=0), role smallint NOT NULL CHECK(role IN (1,2)),
		character_id uuid NOT NULL, player_id integer NOT NULL CHECK(player_id>0), session_id varchar(128),
		attribution smallint NOT NULL CHECK(attribution BETWEEN 0 AND 6), occurred_at bigint NOT NULL CHECK(occurred_at>0),
		weapon_hash bigint CHECK(weapon_hash BETWEEN 1 AND 4294967295),
		x real CHECK(x BETWEEN -20000 AND 20000), y real CHECK(y BETWEEN -20000 AND 20000), z real CHECK(z BETWEEN -3000 AND 3000),
		PRIMARY KEY(event_id,ordinal), CHECK((role=1)=(ordinal=0)), CHECK((x IS NULL)=(y IS NULL) AND (x IS NULL)=(z IS NULL))
	);
	CREATE INDEX ix_character_damage_participant ON character_damage_participants(character_id,event_id);
	CREATE INDEX ix_character_damage_participant_player ON character_damage_participants(player_id,event_id);
	CREATE INDEX ix_character_damage_participant_session ON character_damage_participants(session_id,event_id);
	""";
}
