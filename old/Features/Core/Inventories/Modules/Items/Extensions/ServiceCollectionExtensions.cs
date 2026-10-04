using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Extensions;

/// <summary>
/// Реєструє залежності модуля предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddPolicies()
			.AddData()
			.AddPersistence()
			.AddOperations();
	}
}
