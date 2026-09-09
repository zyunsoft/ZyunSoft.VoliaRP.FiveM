using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Реєструє залежності feature-layer.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі feature-залежності до контейнера.
	/// </summary>
	internal static IServiceCollection AddFeatures(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddDatabase(configuration)
			.AddApi(configuration);
	}
}
