namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;

/// <summary>Власник перевірки й збереження окремого виду змін.</summary>
public interface ISynchronizationHandler
{
	string Kind { get; }
	Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries, CancellationToken cancellationToken);
}
