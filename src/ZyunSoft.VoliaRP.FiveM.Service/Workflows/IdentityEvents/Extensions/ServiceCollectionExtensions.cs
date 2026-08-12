using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddIdentityEventWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddTransient<DispatchIdentitySessionTerminatedWorkflow>();
		_ = services.AddTransient<DispatchIdentityEventWorkflow>();
		_ = services.AddServiceEventPayload<IdentitySessionTerminatedPayload>();
		_ = services.AddServiceEventPayload<IdentityEventPayload>();

		return services;
	}
}
