using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization;

internal sealed class DamageHistorySynchronizationHandler(IDamageHistoryRepository repository, TimeProvider timeProvider) : ISynchronizationHandler
{
	public string Kind => DamageEventCodec.Kind;
	public Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken)
	{
		DamageEvent[] events = [.. entries.Select(entry =>
		{
			DamageEvent item = DamageEventCodec.Decode(entry.CharacterId, entry.Data);
			if (entry.Key != $"{Kind}:{item.Id}" || item.At > entry.ObservedAtUnixMilliseconds)
			{
				throw new DamageHistoryEventInvalidException();
			}
			return item;
		})];
		long cutoff = (timeProvider.GetUtcNow() - DamageArchivePolicy.Retention).ToUnixTimeMilliseconds();
		return repository.AppendAsync([.. events.Where(item => item.At >= cutoff && DamageArchivePolicy.Includes(item))], cancellationToken);
	}
}
