using ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Extensions;

/// <summary>
/// Реєструє workflow підключення користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPlayerConnectionWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<PlayerConnectionWorkflow>();
		return services;
	}
}
