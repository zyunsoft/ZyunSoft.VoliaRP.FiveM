namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі country access.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<BlockedCountryCache>();
		_ = services.AddSingleton<BlockedCountryRepository, BlockedCountryPersistence>();

		return services;
	}
}
