namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<CountryCache>();
		_ = services.AddSingleton<CountryRepository, CountryPersistence>();

		return services;
	}
}
