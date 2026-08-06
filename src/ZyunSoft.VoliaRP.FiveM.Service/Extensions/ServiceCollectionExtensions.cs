using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Extensions;

/// <summary>
/// Реєструє залежності Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі залежності Service до контейнера.
	/// </summary>
	public static IServiceCollection AddServiceDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddInfrastructureDependencies(configuration)
			.AddPresentationDependencies(configuration);
	}
}
