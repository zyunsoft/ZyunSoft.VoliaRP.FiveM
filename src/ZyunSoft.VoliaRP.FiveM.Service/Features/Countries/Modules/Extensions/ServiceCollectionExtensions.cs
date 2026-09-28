using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Extensions;

/// <summary>
/// Прокидає залежності модулів фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddRestrictions(configuration);
	}
}
