using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Synchronize;

/// <summary>Зберігає валідну зміну стану та публікує її на сервер.</summary>
internal sealed class AirAlertSynchronizeUseCase(
	IAirAlertRepository airAlertRepository,
	EventPublisher eventPublisher)
{
	public async Task<IReadOnlyList<AirAlertLocation>?> ExecuteAsync(
		CancellationToken cancellationToken = default)
	{
		IReadOnlyList<AirAlertLocation> locations = await airAlertRepository.FetchLatestAsync(cancellationToken);
		IReadOnlyList<AirAlertLocation>? previous = await airAlertRepository.FindAsync(cancellationToken);
		IReadOnlyList<AirAlertLocation> current = CreateSnapshot(locations);
		var changed = HasChanged(previous, current);

		if (!changed)
		{
			await airAlertRepository.StoreAsync(current, cancellationToken);
			return null;
		}

		_ = await eventPublisher.PublishAsync(
			new AirAlertStatusUpdatedEvent { Alerts = current },
			cancellationToken: cancellationToken);
		await airAlertRepository.StoreAsync(current, cancellationToken);
		return current;
	}

	private static IReadOnlyList<AirAlertLocation> CreateSnapshot(
		IReadOnlyList<AirAlertLocation> locations)
	{
		Dictionary<string, AirAlertLocation> uniqueLocations = new(StringComparer.OrdinalIgnoreCase);
		foreach (AirAlertLocation location in locations)
		{
			uniqueLocations.MergeByName(location);
		}

		return uniqueLocations.ToOrderedList();
	}

	private static bool HasChanged(
		IReadOnlyList<AirAlertLocation>? previous,
		IReadOnlyList<AirAlertLocation> current)
	{
		if (previous is null || previous.Count != current.Count)
		{
			return true;
		}

		AirAlertLocation[] oldAlerts = [.. previous
			.OrderBy(static alert => alert.Name, StringComparer.OrdinalIgnoreCase)
			.ThenBy(static alert => alert.Name, StringComparer.Ordinal)
			.ThenBy(static alert => alert.AlertType, StringComparer.Ordinal)];
		AirAlertLocation[] newAlerts = [.. current
			.OrderBy(static alert => alert.Name, StringComparer.OrdinalIgnoreCase)
			.ThenBy(static alert => alert.Name, StringComparer.Ordinal)
			.ThenBy(static alert => alert.AlertType, StringComparer.Ordinal)];
		return !oldAlerts.SequenceEqual(newAlerts);
	}
}
