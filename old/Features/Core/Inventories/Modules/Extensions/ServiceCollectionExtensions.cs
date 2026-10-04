using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Extensions;

/// <summary>
/// Прокидає залежності модулів інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddItems()
			.AddOperationHistory();
	}
}
