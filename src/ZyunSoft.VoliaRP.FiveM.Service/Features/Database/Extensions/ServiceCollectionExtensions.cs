using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.BlockedCountries.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Extensions;

/// <summary>
/// Компонує залежності database-фіч.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDatabase(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddBlockedCountries()
			.AddEvents(configuration)
			.AddInventories()
			.AddUsers();
	}
}
