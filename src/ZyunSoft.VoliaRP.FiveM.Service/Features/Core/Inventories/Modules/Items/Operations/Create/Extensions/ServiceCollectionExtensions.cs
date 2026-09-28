using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create.Extensions;

/// <summary>
/// Реєструє операцію створення предмета інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped(serviceProvider =>
			new InventoryItemCreateOperation(
				serviceProvider.GetRequiredService<InventoryItemRepository>(),
				serviceProvider.GetRequiredService<InventoryItemDefinitionStore>(),
				serviceProvider.GetRequiredService<InventoryRepository>(),
				serviceProvider.GetRequiredService<InventoryResolver>(),
				serviceProvider.GetRequiredService<IUnitOfWork>(),
				serviceProvider.GetRequiredService<InventoryOperationRepository>()));

		return services;
	}
}
