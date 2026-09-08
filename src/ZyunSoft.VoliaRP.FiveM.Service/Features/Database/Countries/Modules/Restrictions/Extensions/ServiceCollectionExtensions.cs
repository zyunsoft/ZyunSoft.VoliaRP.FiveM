using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Extensions;

/// <summary>
/// Реєструє залежності модуля обмежень країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRestrictions(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
