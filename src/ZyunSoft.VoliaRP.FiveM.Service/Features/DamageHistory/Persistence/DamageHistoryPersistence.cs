using System.Security.Cryptography;
using System.Text.Json;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Persistence;

internal sealed class DamageHistoryPersistence(NpgsqlDataSource dataSource, PostgreSqlTransaction transaction)
 : PostgreSqlPersistenceBase(dataSource, transaction), IDamageHistoryRepository
{
	public async Task AppendAsync(IReadOnlyList<DamageEvent> events, CancellationToken cancellationToken)
	{
		if (events.Count == 0)
		{
			return;
		}

		var rows = JsonSerializer.Serialize(events.Select(item => new
		{
			id = item.Id,
			victim_id = item.VictimId,
			attacker_id = item.AttackerId,
			victim_session = item.VictimSession,
			attacker_session = item.AttackerSession,
			victim_player_id = item.VictimPlayerId,
			attacker_player_id = item.AttackerPlayerId,
			occurred_at = item.At,
			ordinal = item.Order,
			kind = item.Kind,
			cause = item.Cause,
			cause_key = item.CauseKey,
			health_delta = item.HealthDelta,
			armour_delta = item.ArmourDelta,
			weapon_hash = item.WeaponHash,
			bone = item.Bone,
			attribution = item.Attribution,
			confidence = item.Confidence,
			resolution = item.Resolution,
			dimension = item.Dimension,
			x = item.X,
			y = item.Y,
			z = item.Z,
			attacker_x = item.AttackerX,
			attacker_y = item.AttackerY,
			attacker_z = item.AttackerZ,
			vehicle_model = item.VehicleModel,
			vehicle_network_id = item.VehicleNetworkId,
			source_label = item.SourceLabel,
			episode_id = item.EpisodeId,
			related_damage_id = item.RelatedDamageId,
			contributors = item.Contributors is null ? (JsonElement?)null : JsonSerializer.SerializeToElement(item.Contributors, JsonSerializerOptions.Web),
			fingerprint = Convert.ToHexString(SHA256.HashData(JsonSerializer.SerializeToUtf8Bytes(item)))
		}));
		IReadOnlyList<Guid> conflicts = await QueryManyAsync<Guid>("""
   WITH incoming AS (SELECT * FROM jsonb_to_recordset(@Rows::jsonb) AS r(id uuid, victim_id uuid, attacker_id uuid, victim_session varchar(128), attacker_session varchar(128), victim_player_id integer, attacker_player_id integer, occurred_at bigint, ordinal bigint, kind smallint, cause smallint, cause_key varchar(64), health_delta real, armour_delta real, weapon_hash bigint, bone integer, attribution smallint, confidence smallint, resolution smallint, dimension integer, x real, y real, z real, attacker_x real, attacker_y real, attacker_z real, vehicle_model bigint, vehicle_network_id integer, source_label varchar(160), episode_id varchar(96), related_damage_id uuid, contributors jsonb, fingerprint text)),
   written AS (INSERT INTO character_damage_events AS current (id, victim_id, attacker_id, victim_session, attacker_session, victim_player_id, attacker_player_id, occurred_at, ordinal, kind, cause, cause_key, health_delta, armour_delta, weapon_hash, bone, attribution, confidence, resolution, dimension, x, y, z, attacker_x, attacker_y, attacker_z, vehicle_model, vehicle_network_id, source_label, episode_id, related_damage_id,contributors,fingerprint)
    SELECT r.id, r.victim_id, r.attacker_id, r.victim_session, r.attacker_session, r.victim_player_id, r.attacker_player_id, r.occurred_at, r.ordinal, r.kind, r.cause, r.cause_key, r.health_delta, r.armour_delta, r.weapon_hash, r.bone, r.attribution, r.confidence, r.resolution, r.dimension, r.x, r.y, r.z, r.attacker_x, r.attacker_y, r.attacker_z, r.vehicle_model, r.vehicle_network_id, r.source_label, r.episode_id, r.related_damage_id,r.contributors,decode(r.fingerprint,'hex') FROM incoming r ORDER BY r.id
    ON CONFLICT (id) DO UPDATE SET id=EXCLUDED.id WHERE current.fingerprint=EXCLUDED.fingerprint RETURNING id)
   SELECT incoming.id FROM incoming LEFT JOIN written USING(id) WHERE written.id IS NULL;
   """, new { Rows = rows }, cancellationToken);
		if (conflicts.Count != 0)
		{
			throw new DamageHistoryEventConflictException();
		}
	}
	public async Task<IReadOnlyList<DamageEventModel>> SearchAsync(DamageHistoryQuery query, CancellationToken cancellationToken)
	{
		IReadOnlyList<string> rows = await QueryManyAsync<string>("""
   SELECT jsonb_build_object('event',jsonb_build_object(
     'id',e.id,
     'victimId',e.victim_id,
     'attackerId',e.attacker_id,
     'victimSession',e.victim_session,
     'attackerSession',e.attacker_session,
     'victimPlayerId',e.victim_player_id,
     'attackerPlayerId',e.attacker_player_id,
     'at',e.occurred_at,
     'order',e.ordinal,
     'kind',e.kind,
     'cause',e.cause,
     'causeKey',e.cause_key,
     'healthDelta',e.health_delta,
     'armourDelta',e.armour_delta,
     'weaponHash',e.weapon_hash,
     'bone',e.bone,
     'attribution',e.attribution,
     'confidence',e.confidence,
     'resolution',e.resolution,
     'dimension',e.dimension,
     'x',e.x,
     'y',e.y,
     'z',e.z,
     'attackerX',e.attacker_x,
     'attackerY',e.attacker_y,
     'attackerZ',e.attacker_z,
     'vehicleModel',e.vehicle_model,
     'vehicleNetworkId',e.vehicle_network_id,
     'sourceLabel',e.source_label,
     'episodeId',e.episode_id,
     'relatedDamageId',e.related_damage_id, 'contributors',e.contributors),
    'attacker',CASE WHEN e.attacker_id IS NULL THEN NULL ELSE jsonb_build_object('characterId',e.attacker_id,
     'publicId',e.attacker_player_id,'firstName',a.first_name,'lastName',a.last_name,'gender',a.gender) END)::text
   FROM character_damage_events e LEFT JOIN characters a ON a.item_id=e.attacker_id
   WHERE e.occurred_at BETWEEN @From AND @Until
    AND (NOT @CurrentLifeOnly OR e.occurred_at > COALESCE((
     SELECT reset.occurred_at FROM character_damage_events reset
     WHERE reset.victim_id=@VictimId AND reset.kind IN (@ConsciousnessKind,@RecoveryKind) AND reset.occurred_at<=@Until
     ORDER BY reset.occurred_at DESC LIMIT 1),0))
    AND (@VictimId::uuid IS NULL OR e.victim_id=@VictimId)
    AND (@AttackerId::uuid IS NULL OR e.attacker_id=@AttackerId OR e.contributors @> jsonb_build_array(jsonb_build_object('characterId',@AttackerId::uuid)))
    AND (@PlayerId::integer IS NULL OR e.victim_player_id=@PlayerId OR e.attacker_player_id=@PlayerId OR e.contributors @> jsonb_build_array(jsonb_build_object('playerId',@PlayerId::integer)))
    AND (@SessionId::text IS NULL OR e.victim_session=@SessionId OR e.attacker_session=@SessionId OR e.contributors @> jsonb_build_array(jsonb_build_object('sessionId',@SessionId::text)))
    AND (@Kind::smallint IS NULL OR e.kind=@Kind) AND (@Dimension::integer IS NULL OR e.dimension=@Dimension)
    AND (@Radius::real IS NULL OR (e.x-@X)^2+(e.y-@Y)^2+(e.z-@Z)^2<=@Radius*@Radius)
   ORDER BY e.occurred_at DESC,e.ordinal DESC,e.id DESC LIMIT @Limit OFFSET @Offset;
   """, new
		{
			query.From,
			query.Until,
			query.VictimId,
			query.CurrentLifeOnly,
			ConsciousnessKind = (short)DamageEventKind.ConsciousnessLost,
			RecoveryKind = (short)DamageEventKind.Recovery,
			query.AttackerId,
			query.PlayerId,
			query.SessionId,
			Kind = (short?)query.Kind,
			query.Dimension,
			query.X,
			query.Y,
			query.Z,
			query.Radius,
			query.Limit,
			query.Offset
		}, cancellationToken);
		return [.. rows.Select(row => JsonSerializer.Deserialize<DamageEventModel>(row, JsonSerializerOptions.Web)
			?? throw new DamageHistoryStorageInvalidException())];
	}
}
