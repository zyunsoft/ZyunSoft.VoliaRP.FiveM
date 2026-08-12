namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Events.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAuthorizationEventWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddTransient<ProcessAuthorizationFlowEventWorkflow>();

		return services;
	}
}
