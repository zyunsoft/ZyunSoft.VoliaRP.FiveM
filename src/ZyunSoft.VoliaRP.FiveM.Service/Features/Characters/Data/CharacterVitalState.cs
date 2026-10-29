using System.Text.Json;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Фізичне HP відділене від технічного HP рушія й окремого запасу свідомості.</summary>
public sealed record CharacterVitalState
{
	public double HealthPercent { get; }
	public JsonElement? InjuryState { get; }
	public bool IsKnocked => InjuryState is { } state && state.TryGetProperty("episode", out JsonElement episode) && episode.ValueKind == JsonValueKind.Object;
	public static CharacterVitalState Healthy { get; } = new(100, null);
	public CharacterVitalState(double healthPercent, JsonElement? injuryState)
	{
		if (!double.IsFinite(healthPercent) || healthPercent < 0 || healthPercent > 100)
		{
			throw new ArgumentOutOfRangeException(nameof(healthPercent));
		}

		if (injuryState is { } state)
		{
			if (state.ValueKind != JsonValueKind.Object || !state.TryGetProperty("history", out JsonElement history) || (history.ValueKind != JsonValueKind.Array && !(history.ValueKind == JsonValueKind.Object && !history.EnumerateObject().Any()))
			 || (history.ValueKind == JsonValueKind.Array && history.GetArrayLength() > 4096) || !state.TryGetProperty("version", out JsonElement version) || version.ValueKind != JsonValueKind.Number || !version.TryGetInt64(out var revision) || revision < 0
			 || !state.TryGetProperty("sequence", out JsonElement sequence) || sequence.ValueKind != JsonValueKind.Number || !sequence.TryGetInt64(out var number) || number < 0)
			{
				throw new ArgumentException("Некоректний стан ушкоджень.", nameof(injuryState));
			}

			if (state.TryGetProperty("episode", out JsonElement episode) && episode.ValueKind != JsonValueKind.Null)
			{
				if (episode.ValueKind != JsonValueKind.Object || !episode.TryGetProperty("phase", out JsonElement phase)
				 || phase.ValueKind != JsonValueKind.String || phase.GetString() is not ("knocked" or "recovering") || !episode.TryGetProperty("id", out JsonElement id) || id.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(id.GetString())
				 || !episode.TryGetProperty("startedAt", out JsonElement started) || started.ValueKind != JsonValueKind.Number || !started.TryGetInt64(out var start) || start <= 0
				 || !episode.TryGetProperty("deadline", out JsonElement deadline) || deadline.ValueKind != JsonValueKind.Number || !deadline.TryGetInt64(out var end) || end < start
				 || !episode.TryGetProperty("cause", out JsonElement cause) || cause.ValueKind != JsonValueKind.Object)
				{
					throw new ArgumentException("Некоректний епізод ноку.", nameof(injuryState));
				}
			}
		}
		HealthPercent = healthPercent;
  InjuryState = injuryState?.Clone();
	}
}
