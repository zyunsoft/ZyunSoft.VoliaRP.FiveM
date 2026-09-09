using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Компонує залежності workflow-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі залежності workflow-рівня до контейнера.
	/// </summary>
	internal static IServiceCollection AddWorkflows(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddDatabase()
			.AddSecurity()
			.AddSynchronizers(configuration);
	}
}
