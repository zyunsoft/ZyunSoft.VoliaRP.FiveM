using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization;

/// <summary>Version 1 compact array; offsets are shared with shared/player/damage-history.lua.</summary>
public static class DamageEventCodec
{
	public const string Kind = "character.damage";
	public const int FieldCount = 31;
	public static DamageEvent Decode(Guid victim, JsonElement data)
	{
		try
		{
			return DecodeCore(victim, data);
		}
		catch (Exception error) when (error is InvalidOperationException or FormatException or OverflowException or JsonException)
		{
			throw new DamageHistoryEventInvalidException(error);
		}
	}

	private static DamageEvent DecodeCore(Guid victim, JsonElement data)
	{
		if (!data.TryGetProperty("v", out JsonElement version) || version.GetInt32() != 1 || !data.TryGetProperty("e", out JsonElement a)
		 || a.ValueKind != JsonValueKind.Array || a.GetArrayLength() != FieldCount)
		{
			throw new DamageHistoryEventInvalidException();
		}

		string? Text(int index, int maximum)
		{
			JsonElement value = a[index];
			if (value.ValueKind == JsonValueKind.Null)
			{
				return null;
			}

			var text = value.GetString();
			if (string.IsNullOrWhiteSpace(text) || text.Length > maximum)
			{
				throw new DamageHistoryEventInvalidException();
			}

			return text;
		}

		long Number(int index, long minimum, long maximum)
		{
			var value = a[index].GetInt64();
			if (value < minimum || value > maximum)
			{
				throw new DamageHistoryEventInvalidException();
			}

			return value;
		}

		long? OptionalNumber(int index, long minimum, long maximum)
		{
			return a[index].ValueKind == JsonValueKind.Null ? null : Number(index, minimum, maximum);
		}

		Guid? Id(int index)
		{
			var text = Text(index, 36);
			if (text is null)
			{
				return null;
			}

			if (!Guid.TryParse(text, out Guid id) || id == Guid.Empty)
			{
				throw new DamageHistoryEventInvalidException();
			}

			return id;
		}

		float Real(int index, float minimum, float maximum)
		{
			var value = a[index].GetSingle();
			if (!float.IsFinite(value) || value < minimum || value > maximum)
			{
				throw new DamageHistoryEventInvalidException();
			}

			return value;
		}

		float? OptionalReal(int index, float minimum, float maximum)
		{
			return a[index].ValueKind == JsonValueKind.Null ? null : Real(index, minimum, maximum);
		}

		DamageEvent item = new()
		{
			Id = Id(0) ?? throw new DamageHistoryEventInvalidException(),
			VictimId = victim,
			Order = Number(1, 1, long.MaxValue),
			At = Number(2, 1, long.MaxValue),
			Kind = (DamageEventKind)Number(3, 1, 4),
			Cause = (DamageCause)Number(4, 0, 255),
			CauseKey = Text(5, 64),
			HealthDelta = Real(6, 0, 1000),
			ArmourDelta = Real(7, 0, 1000),
			WeaponHash = OptionalNumber(8, 1, uint.MaxValue),
			Bone = (int?)OptionalNumber(9, 0, 65535),
			Attribution = (DamageAttribution)Number(10, 0, (short)DamageAttribution.VehiclePusher),
			Confidence = (DamageConfidence)Number(11, 0, 5),
			VictimPlayerId = (int)Number(12, 1, int.MaxValue),
			VictimSession = Text(13, 128),
			AttackerId = Id(14),
			AttackerPlayerId = (int?)OptionalNumber(15, 1, int.MaxValue),
			AttackerSession = Text(16, 128),
			Dimension = (int)Number(17, 0, int.MaxValue),
			X = Real(18, -20000, 20000),
			Y = Real(19, -20000, 20000),
			Z = Real(20, -3000, 3000),
			AttackerX = OptionalReal(21, -20000, 20000),
			AttackerY = OptionalReal(22, -20000, 20000),
			AttackerZ = OptionalReal(23, -3000, 3000),
			VehicleModel = OptionalNumber(24, 0, uint.MaxValue),
			VehicleNetworkId = (int?)OptionalNumber(25, 1, int.MaxValue),
			SourceLabel = Text(26, 160),
			EpisodeId = Text(27, 96),
			Resolution = (DamageResolution)Number(28, 0, 5),
			RelatedDamageId = Id(29),
			Contributors = a[30].ValueKind == JsonValueKind.Null ? null : a[30].Deserialize<DamageContributor[]>(JsonSerializerOptions.Web)
		};
		if (victim == Guid.Empty || !Enum.IsDefined(item.Cause) || item.Cause == DamageCause.Custom != (item.CauseKey is not null)
		 || (item.Kind != DamageEventKind.Damage && item.EpisodeId is null)
		 || (item.Kind is DamageEventKind.Damage or DamageEventKind.Knock && item.Resolution != DamageResolution.None)
		 || (item.Kind is DamageEventKind.ConsciousnessLost or DamageEventKind.Recovery && item.Resolution == DamageResolution.None)
		 || (item.AttackerId is null) != (item.AttackerPlayerId is null)
		 || (item.AttackerX is null) != (item.AttackerY is null) || (item.AttackerX is null) != (item.AttackerZ is null))
		{
			throw new DamageHistoryEventInvalidException();
		}

		if (item.Contributors is { } sources && (sources.Length is < 2 or > 4096 || sources.Any(source => source is null
			|| source.CharacterId == Guid.Empty || source.PlayerId <= 0 || source.SessionId?.Length > 128
			|| source.WeaponHash is <= 0 or > uint.MaxValue || source.At <= 0 || Math.Abs(source.At - item.At) > 2000
			|| (source.X is null) != (source.Y is null) || (source.X is null) != (source.Z is null)
			|| (source.X is { } x && (!float.IsFinite(x) || Math.Abs(x) > 20000))
			|| (source.Y is { } y && (!float.IsFinite(y) || Math.Abs(y) > 20000))
			|| (source.Z is { } z && (!float.IsFinite(z) || Math.Abs(z) > 3000)))))
		{
			throw new DamageHistoryEventInvalidException();
		}

		return item;
	}
}
