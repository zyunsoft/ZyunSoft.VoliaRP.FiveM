using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Extensions;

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
