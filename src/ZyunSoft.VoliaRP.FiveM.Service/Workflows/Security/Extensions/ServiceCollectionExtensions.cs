using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.Extensions;

/// <summary>
/// Компонує security workflow-и.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSecurity(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCountryRestriction();
	}
}
