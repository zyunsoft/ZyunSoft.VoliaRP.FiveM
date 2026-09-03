using ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Компонує залежності workflow-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі залежності workflow-рівня до контейнера.
	/// </summary>
	internal static IServiceCollection AddWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPlayerConnectionWorkflowDependencies();
	}
}
