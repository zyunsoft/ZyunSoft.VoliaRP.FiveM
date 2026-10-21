using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.UseCases.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Extensions;

/// <summary>Компонує залежності фічі повітряних тривог.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAirAlerts(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPersistence(configuration)
			.AddUseCases(configuration)
			.AddEventPayload<AirAlertStatusUpdatedEvent>();
	}
}
