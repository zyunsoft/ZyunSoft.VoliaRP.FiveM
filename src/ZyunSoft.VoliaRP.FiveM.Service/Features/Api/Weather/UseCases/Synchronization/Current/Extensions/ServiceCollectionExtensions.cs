using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Presentation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Extensions;

/// <summary>
/// Реєструє use case синхронізації поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCurrent(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddScoped<WeatherCurrentSynchronizationUseCase>();

		return services
			.AddPresentation(configuration)
			.AddEventPayload<WeatherCurrentUpdatedEvent>();
	}
}
