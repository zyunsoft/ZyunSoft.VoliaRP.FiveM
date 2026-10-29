using System.Text.Json.Serialization;
using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;

internal sealed class CharacterVitalsSynchronizationHandler(ICharacterRepository repository, JsonSerializerOptions options) : ISynchronizationHandler
{
	public string Kind => "character.vitals";
	private sealed record Payload([property: JsonRequired] double HealthPercent, JsonElement? InjuryState);
	public Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken)
	{
		CharacterVitalsUpdate[] updates = [.. entries.Select(entry =>
		{
			if (entry.Key != $"{Kind}:{entry.CharacterId}")
			{
				throw new ArgumentException("Некоректний ключ стану.");
			}

			Payload data = entry.Data.Deserialize<Payload>(options) ?? throw new ArgumentException("Стан відсутній.");
			return new CharacterVitalsUpdate(entry.CharacterId, entry.ObservedAtUnixMilliseconds, new CharacterVitalState(data.HealthPercent, data.InjuryState));
		})];
		return repository.SaveVitalsAsync(updates, cancellationToken);
	}
}
