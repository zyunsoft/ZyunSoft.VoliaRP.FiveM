using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization;

/// <summary>Приймає один перевірений пакет позицій від довіреного сервера FiveM.</summary>
public sealed class CharacterPositionsSynchronizeUseCase(ICharacterRepository repository, TimeProvider timeProvider)
{
	public Task<IReadOnlyList<Guid>> ExecuteAsync(IReadOnlyList<CharacterPositionUpdate> positions, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(positions);
		DateTimeOffset now = timeProvider.GetUtcNow();
		if (positions.Count > 4096 || positions.Any(item => item is null || item.CharacterId == Guid.Empty
			|| item.ObservedAtUnixMilliseconds <= 0 || item.ObservedAtUnixMilliseconds > now.AddMinutes(1).ToUnixTimeMilliseconds())
			|| positions.Select(item => item.CharacterId).Distinct().Count() != positions.Count)
		{
			throw new CharacterPositionInvalidException();
		}

		return positions.Count == 0 ? Task.FromResult<IReadOnlyList<Guid>>([]) : repository.SavePositionsAsync(positions, now, cancellationToken);
	}
}
