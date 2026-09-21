using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Extensions;

/// <summary>
/// Компонує use case-и синхронізації погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronization(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCurrent(configuration)
			.AddForecast(configuration);
	}
}
