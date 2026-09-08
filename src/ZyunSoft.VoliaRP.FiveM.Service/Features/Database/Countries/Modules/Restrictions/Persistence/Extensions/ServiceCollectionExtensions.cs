namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля обмежень країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<CountryRestrictionCache>();
		_ = services.AddSingleton<CountryRestrictionRepository, CountryRestrictionPersistence>();

		return services;
	}
}
