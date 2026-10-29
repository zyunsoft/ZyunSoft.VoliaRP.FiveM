using System.Text.Json.Serialization;
using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;

internal sealed class CharacterSessionSynchronizationHandler(ICharacterRepository repository, JsonSerializerOptions options) : ISynchronizationHandler
{
	public string Kind => "character.session";
	private sealed record Payload([property: JsonRequired] string SessionId, [property: JsonRequired] string ServerId, [property: JsonRequired] int PlayerId, [property: JsonRequired] long StartedAt, [property: JsonRequired] long LastSeenAt, long? EndedAt);
	public Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken)
	{
		CharacterSessionUpdate[] updates = [.. entries.Select(entry =>
		{
			Payload data = entry.Data.Deserialize<Payload>(options) ?? throw new ArgumentException("Сесія відсутня.");
			if (string.IsNullOrWhiteSpace(data.SessionId) || data.SessionId.Length > 128 || entry.Key != $"{Kind}:{data.SessionId}"
		 || string.IsNullOrWhiteSpace(data.ServerId) || data.ServerId.Length > 64 || data.PlayerId <= 0 || data.StartedAt <= 0
		 || data.LastSeenAt < data.StartedAt || data.LastSeenAt > entry.ObservedAtUnixMilliseconds
		 || (data.EndedAt is { } end && (end < data.LastSeenAt || end > entry.ObservedAtUnixMilliseconds)))
			{
				throw new ArgumentException("Некоректний інтервал сесії.");
			}

			return new CharacterSessionUpdate(entry.CharacterId, data.SessionId, data.ServerId, data.PlayerId, data.StartedAt, data.LastSeenAt, data.EndedAt);
		})];
		return repository.SaveSessionsAsync(updates, cancellationToken);
	}
}
