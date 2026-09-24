using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Policies.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Extensions;

/// <summary>
/// Реєструє залежності фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCountries(
		this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddPolicies()
			.AddPersistence()
			.AddModules();
	}
}
