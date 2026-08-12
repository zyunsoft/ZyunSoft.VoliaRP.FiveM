using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Events.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAuthorizationWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddMemoryCache();
		_ = services.AddSingleton<Completion.AuthorizationCompletionCoordinator>();
		_ = services.AddTransient<StartAuthorizationWorkflow>();
		_ = services.AddTransient<Registration.StartAuthorizationRegistrationWorkflow>();
		_ = services.AddTransient<Completion.CompleteAuthorizationWorkflow>();
		_ = services.AddTransient<Sessions.ValidateAuthorizationSessionWorkflow>();
		_ = services.AddAuthorizationEventWorkflowDependencies();
		_ = services.AddServiceEventPayload<Completion.AuthorizationCompletionStateChangedPayload>();

		return services;
	}
}
