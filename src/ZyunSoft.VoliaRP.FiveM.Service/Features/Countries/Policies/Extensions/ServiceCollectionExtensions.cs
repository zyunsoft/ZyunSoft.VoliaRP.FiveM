using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Access.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Extensions;

/// <summary>
/// Реєструє політики фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPolicies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddAccess();
	}
}
