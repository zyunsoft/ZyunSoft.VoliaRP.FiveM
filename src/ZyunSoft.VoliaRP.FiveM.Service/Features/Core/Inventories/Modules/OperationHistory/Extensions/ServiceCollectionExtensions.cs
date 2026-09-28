using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Extensions;

/// <summary>
/// Реєструє збереження журналу інвентарних операцій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperationHistory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddData()
			.AddPersistence();
	}
}
