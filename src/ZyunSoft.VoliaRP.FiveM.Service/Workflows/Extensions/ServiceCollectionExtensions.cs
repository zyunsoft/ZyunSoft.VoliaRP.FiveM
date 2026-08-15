using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.TwoFactorAuthentication.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Компонує залежності workflow-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddAuthorizationWorkflowDependencies()
			.AddCharacterWorkflowDependencies()
			.AddIdentityEventWorkflowDependencies()
			.AddTwoFactorAuthenticationWorkflowDependencies();
	}
}
