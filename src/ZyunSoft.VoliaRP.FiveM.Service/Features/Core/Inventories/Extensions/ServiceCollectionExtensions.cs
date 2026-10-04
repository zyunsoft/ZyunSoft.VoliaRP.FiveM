using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

/// <summary>
/// Реєструє залежності ядра інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddOperations()
			.AddPersistence()
			.AddModules();
	}
}
