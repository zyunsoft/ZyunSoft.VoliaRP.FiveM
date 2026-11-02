using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;

internal sealed class CharacterVitalsSynchronizationHandler(ICharacterRepository repository, JsonSerializerOptions options) : ISynchronizationHandler
{
	public string Kind => "character.vitals";
	private sealed record Payload([property: JsonRequired] double HealthPercent, [property: JsonRequired] CharacterInjuryState InjuryState);
	public Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken)
	{
		CharacterVitalsUpdate[] updates = [.. entries.Select(entry =>
		{
			if (entry.Key != $"{Kind}:{entry.CharacterId}")
			{
				throw new CharacterInjuryStateInvalidException();
			}

			Payload data = entry.Data.Deserialize<Payload>(options) ?? throw new CharacterInjuryStateInvalidException();
			if (data.InjuryState is null) { throw new CharacterInjuryStateInvalidException(); } return new CharacterVitalsUpdate(entry.CharacterId, entry.ObservedAtUnixMilliseconds, new CharacterVitalState(data.HealthPercent, data.InjuryState));
		})];
		return repository.SaveVitalsAsync(updates, cancellationToken);
	}
}
