using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Policies.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

/// <summary>
/// Реєструє залежності фічі інвентарів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.Configure<InventoryItemOwnershipOptions>(options =>
			options.AddOwnerType(InventoryItemOwnerCodes.Item));
		_ = services.AddScoped<InventoryResolver>();
		_ = services.AddSingleton<InventoryFactory>();

		return services
			.AddPolicies()
			.AddData()
			.AddPersistence()
			.AddModules();
	}
}
