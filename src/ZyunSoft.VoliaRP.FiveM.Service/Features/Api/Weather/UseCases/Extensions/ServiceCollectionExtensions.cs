using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Extensions;

/// <summary>
/// Компонує use case-и погодної фічі.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddSynchronization(configuration);
	}
}
