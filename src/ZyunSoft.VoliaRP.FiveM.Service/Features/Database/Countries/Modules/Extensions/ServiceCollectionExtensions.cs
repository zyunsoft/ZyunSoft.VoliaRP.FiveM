using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Extensions;

/// <summary>
/// Прокидає залежності модулів фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddRestrictions();
	}
}
