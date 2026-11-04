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
	public async Task DeleteExpiredAsync(long beforeUnixMilliseconds, CancellationToken cancellationToken)
	{
		_ = await ExecuteAsync("DELETE FROM character_damage_events WHERE occurred_at < @Before;",
			new { Before = beforeUnixMilliseconds }, cancellationToken);
	}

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
   written AS (INSERT INTO character_damage_events AS current (id,victim_id,victim_session,victim_player_id,occurred_at,ordinal,kind,cause,cause_key,weapon_hash,bone,attribution,confidence,dimension,x,y,z,vehicle_model,vehicle_network_id,source_label,fingerprint)
    SELECT r.id,r.victim_id,r.victim_session,r.victim_player_id,r.occurred_at,r.ordinal,r.kind,r.cause,r.cause_key,r.weapon_hash,r.bone,r.attribution,r.confidence,r.dimension,r.x,r.y,r.z,r.vehicle_model,r.vehicle_network_id,r.source_label,decode(r.fingerprint,'hex') FROM incoming r ORDER BY r.id
    ON CONFLICT (id) DO UPDATE SET id=EXCLUDED.id WHERE current.fingerprint=EXCLUDED.fingerprint RETURNING id),
   damage AS (INSERT INTO character_damage_details(event_id,health_delta,armour_delta)
    SELECT r.id,r.health_delta,r.armour_delta FROM incoming r JOIN written w USING(id) WHERE r.kind=1 ON CONFLICT DO NOTHING),
   transitions AS (INSERT INTO character_damage_transitions(event_id,episode_id,resolution,related_damage_id)
    SELECT r.id,r.episode_id,r.resolution,r.related_damage_id FROM incoming r JOIN written w USING(id) WHERE r.kind<>1 ON CONFLICT DO NOTHING),
   participants AS (INSERT INTO character_damage_participants(event_id,ordinal,role,character_id,player_id,session_id,attribution,occurred_at,weapon_hash,x,y,z)
    SELECT r.id,0,1,r.attacker_id,r.attacker_player_id,r.attacker_session,r.attribution,r.occurred_at,r.weapon_hash,r.attacker_x,r.attacker_y,r.attacker_z
    FROM incoming r JOIN written w USING(id) WHERE r.attacker_id IS NOT NULL
    UNION ALL
    SELECT r.id,c.ordinality::integer,2,(c.value->>'characterId')::uuid,(c.value->>'playerId')::integer,c.value->>'sessionId',0,
     (c.value->>'at')::bigint,(c.value->>'weaponHash')::bigint,(c.value->>'x')::real,(c.value->>'y')::real,(c.value->>'z')::real
    FROM incoming r JOIN written w USING(id) CROSS JOIN LATERAL jsonb_array_elements(r.contributors) WITH ORDINALITY c
    ON CONFLICT DO NOTHING)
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
   WITH evidence AS (
    SELECT e.*,COALESCE(d.health_delta,0) AS health_delta,COALESCE(d.armour_delta,0) AS armour_delta,
     t.episode_id,COALESCE(t.resolution,0) AS resolution,t.related_damage_id,
     p.character_id AS attacker_id,p.player_id AS attacker_player_id,p.session_id AS attacker_session,
     p.x AS attacker_x,p.y AS attacker_y,p.z AS attacker_z,
     (SELECT jsonb_agg(jsonb_build_object('characterId',c.character_id,'playerId',c.player_id,'sessionId',c.session_id,
      'weaponHash',c.weapon_hash,'at',c.occurred_at,'x',c.x,'y',c.y,'z',c.z) ORDER BY c.ordinal)
      FROM character_damage_participants c WHERE c.event_id=e.id AND c.role=2) AS contributors
    FROM character_damage_events e
    LEFT JOIN character_damage_details d ON d.event_id=e.id
    LEFT JOIN character_damage_transitions t ON t.event_id=e.id
    LEFT JOIN character_damage_participants p ON p.event_id=e.id AND p.role=1
   )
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
   FROM evidence e LEFT JOIN characters a ON a.item_id=e.attacker_id
   WHERE e.occurred_at BETWEEN @From AND @Until
    AND (NOT @CurrentLifeOnly OR e.occurred_at > COALESCE((
     SELECT reset.occurred_at FROM character_damage_events reset
     WHERE reset.victim_id=@VictimId AND reset.kind IN (@ConsciousnessKind,@RecoveryKind) AND reset.occurred_at<=@Until
     ORDER BY reset.occurred_at DESC LIMIT 1),0))
    AND (@VictimId::uuid IS NULL OR e.victim_id=@VictimId)
    AND (@AttackerId::uuid IS NULL OR EXISTS(SELECT 1 FROM character_damage_participants p WHERE p.event_id=e.id AND p.character_id=@AttackerId))
    AND (@PlayerId::integer IS NULL OR e.victim_player_id=@PlayerId OR EXISTS(SELECT 1 FROM character_damage_participants p WHERE p.event_id=e.id AND p.player_id=@PlayerId))
    AND (@SessionId::text IS NULL OR e.victim_session=@SessionId OR EXISTS(SELECT 1 FROM character_damage_participants p WHERE p.event_id=e.id AND p.session_id=@SessionId))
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
