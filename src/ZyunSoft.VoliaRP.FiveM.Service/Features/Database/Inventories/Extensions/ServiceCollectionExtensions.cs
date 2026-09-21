using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Extensions;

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

		return services
			.AddCommands()
			.AddData()
			.AddUseCases()
			.AddPersistence()
			.AddModules();
	}
}
