using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Extensions;

/// <summary>
/// Реєструє залежності фічі списку заблокованих країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBlockedCountries(
		this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
