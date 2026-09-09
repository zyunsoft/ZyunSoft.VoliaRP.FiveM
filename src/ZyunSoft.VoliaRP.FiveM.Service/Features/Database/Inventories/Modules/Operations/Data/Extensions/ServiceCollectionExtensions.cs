using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Extensions;

/// <summary>
/// Прокидає залежності даних операцій над предметами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddData(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddEntries()
			.AddTransfers();
	}
}
