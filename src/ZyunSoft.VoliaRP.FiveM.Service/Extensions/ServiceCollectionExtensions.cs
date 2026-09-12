using ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Services.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Extensions;

/// <summary>
/// Реєструє залежності Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі залежності Service до контейнера.
	/// </summary>
	public static IServiceCollection AddService(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddFeatures(configuration)
			.AddInfrastructure(configuration)
			.AddWorkflows(configuration)
			.AddPresentation(configuration)
			.AddServices();
	}
}
