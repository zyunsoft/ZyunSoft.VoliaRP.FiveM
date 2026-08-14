namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.TwoFactorAuthentication.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTwoFactorAuthenticationWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<TwoFactorAuthenticationWorkflow>();
	}
}
