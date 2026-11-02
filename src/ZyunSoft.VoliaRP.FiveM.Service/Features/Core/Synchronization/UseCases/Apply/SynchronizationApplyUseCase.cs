using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply;

/// <summary>Один атомарний пакет; підтвердження повертається лише після commit усіх власників.</summary>
public sealed class SynchronizationApplyUseCase(IEnumerable<ISynchronizationHandler> handlers, IUnitOfWork unitOfWork, TimeProvider clock)
{
	private readonly Dictionary<string, ISynchronizationHandler> registry = handlers.ToDictionary(handler => handler.Kind, StringComparer.Ordinal);
	public Task<IReadOnlyList<SynchronizationReceipt>> ExecuteAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken = default)
	{
		if (entries is null)
		{
			throw new SynchronizationBatchInvalidException();
		}

		var maximum = clock.GetUtcNow().AddMinutes(1).ToUnixTimeMilliseconds();
		if (entries.Count > 4096 || entries.Any(entry => entry is null || entry.CharacterId == Guid.Empty || entry.Data.ValueKind != JsonValueKind.Object
			|| string.IsNullOrWhiteSpace(entry.Key) || entry.Key.Length > 192 || string.IsNullOrWhiteSpace(entry.Kind) || !registry.ContainsKey(entry.Kind)
			|| entry.ObservedAtUnixMilliseconds <= 0 || entry.ObservedAtUnixMilliseconds > maximum)
			|| entries.Select(entry => entry.Key).Distinct(StringComparer.Ordinal).Count() != entries.Count)
		{
			throw new SynchronizationBatchInvalidException();
		}

		return unitOfWork.ExecuteAsync<IReadOnlyList<SynchronizationReceipt>>(async token =>
		{
			foreach (IGrouping<string, SynchronizationEntry> group in entries.GroupBy(entry => entry.Kind).OrderBy(group => group.Key, StringComparer.Ordinal))
			{
				try { await registry[group.Key].ApplyAsync([.. group], token); }
				catch (Exception exception) when (exception is ArgumentException or JsonException) { throw new SynchronizationBatchInvalidException(exception); }
			}

			return [.. entries.Select(entry => new SynchronizationReceipt(entry.Key, entry.ObservedAtUnixMilliseconds))];
		}, cancellationToken);
	}
}
