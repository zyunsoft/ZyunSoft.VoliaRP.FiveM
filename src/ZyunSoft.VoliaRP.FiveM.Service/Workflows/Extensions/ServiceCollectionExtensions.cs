namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Реєструє залежності workflow-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає залежності workflow-рівня до контейнера.
	/// </summary>
	internal static IServiceCollection AddWorkflows(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services;
	}
}
