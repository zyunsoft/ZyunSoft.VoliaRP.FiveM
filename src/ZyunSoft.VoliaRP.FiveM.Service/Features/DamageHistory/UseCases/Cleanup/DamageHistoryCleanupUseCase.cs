using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup;

/// <summary>
/// Видаляє події, строк зберігання яких минув.
/// </summary>
public sealed class DamageHistoryCleanupUseCase(
	IDamageHistoryRepository repository,
	TimeProvider timeProvider)
{
	public Task ExecuteAsync(CancellationToken cancellationToken = default)
	{
		return repository.DeleteExpiredAsync(
			(timeProvider.GetUtcNow() - DamageArchivePolicy.Retention).ToUnixTimeMilliseconds(),
			cancellationToken);
	}
}
