using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts;

/// <summary>Отримує, кешує та повертає поточні стани тривог за локаціями.</summary>
public interface IAirAlertRepository
{
	Task<IReadOnlyList<AirAlertLocation>> FetchLatestAsync(CancellationToken cancellationToken = default);

	Task<IReadOnlyList<AirAlertLocation>?> FindAsync(CancellationToken cancellationToken = default);

	Task StoreAsync(IReadOnlyList<AirAlertLocation> alerts, CancellationToken cancellationToken = default);
}
