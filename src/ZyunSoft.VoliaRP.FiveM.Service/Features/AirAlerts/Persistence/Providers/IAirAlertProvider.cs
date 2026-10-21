using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers;

/// <summary>Адаптує окремий постачальник тривог до внутрішньої моделі Volia.</summary>
internal interface IAirAlertProvider
{
	string Name { get; }

	Task<IReadOnlyList<AirAlertLocation>> FetchAsync(CancellationToken cancellationToken = default);
}
