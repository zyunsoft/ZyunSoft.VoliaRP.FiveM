namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі country access.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<IpCountryCache>();
		_ = services.AddSingleton<BlockedCountryCache>();
		_ = services.AddSingleton<BlockedCountryRepository, BlockedCountryPersistence>();

		return services;
	}
}
