using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Реєструє залежності feature-layer.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі feature-залежності до контейнера.
	/// </summary>
	internal static IServiceCollection AddFeatureDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddEventsDependencies(configuration)
			.AddWeatherDependencies(configuration)
			.AddCountryAccessDependencies(configuration)
			.AddUsersDependencies();
	}
}
