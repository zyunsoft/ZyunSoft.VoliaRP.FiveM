using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Extensions;

/// <summary>
/// Реєструє залежності модуля обмежень країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRestrictions(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddPersistence(configuration);
	}
}
