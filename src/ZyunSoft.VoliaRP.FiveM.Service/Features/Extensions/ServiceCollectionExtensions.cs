using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Реєструє залежності feature-layer.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі feature-залежності до контейнера.
	/// </summary>
	internal static IServiceCollection AddFeatureDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddServiceEventDependencies(configuration)
			.AddAuthFlowDependencies()
			.AddSessionDependencies()
			.AddTwoFactorAuthenticationDependencies(configuration)
			.AddUserDependencies()
			.AddCharacterDependencies();
	}
}
