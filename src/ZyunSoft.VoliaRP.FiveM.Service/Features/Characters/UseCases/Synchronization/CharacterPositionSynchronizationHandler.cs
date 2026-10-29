using System.Text.Json.Serialization;
using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;

internal sealed class CharacterPositionSynchronizationHandler(CharacterPositionsSynchronizeUseCase useCase, JsonSerializerOptions options) : ISynchronizationHandler
{
	public string Kind => "character.position";
	private sealed record Payload([property: JsonRequired] double X, [property: JsonRequired] double Y, [property: JsonRequired] double Z, [property: JsonRequired] double Heading);
	public async Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken)
	{
		CharacterPositionUpdate[] updates = [.. entries.Select(entry =>
		{
			if (entry.Key != $"{Kind}:{entry.CharacterId}")
			{
				throw new ArgumentException("Некоректний ключ позиції.");
			}

			Payload data = entry.Data.Deserialize<Payload>(options) ?? throw new ArgumentException("Позиція відсутня.");
			return new CharacterPositionUpdate(entry.CharacterId, new CharacterPosition(data.X, data.Y, data.Z, data.Heading), entry.ObservedAtUnixMilliseconds);
		})];
		_ = await useCase.ExecuteAsync(updates, cancellationToken);
	}
}
